class TransferTaUserJob < ApplicationJob
  queue_as :default

  # Transfers posts from a TopAnswers imported user to a local user.
  # Do individually after manual verification. Default is a dry run;
  # use dry_run: false to really do it.
  # @param options [Hash] supports (and requires) community_id, ta_user, local_user.  Supports dry_run (boolean).
  def perform(**options)
    cid = options[:community_id]
    taid = options[:ta_user]
    localid = options[:local_user]
    commit = options[:dry_run] == false

    if [cid, taid, localid].any?(&:blank?)
      logger.fatal "Required args: community_id, ta_user, local_user. Exiting."
      return
    end

    community = Community.find_by(id: cid)

    if community.blank?
      logger.debug "Community #{cid} is missing. Exiting."
      return
    end

    RequestContext.community = community

    ta = User.find_by(id: taid)
    if ta.nil?
      logger.debug "TA user (source for posts) not found. Exiting."
      return
    end

    local = User.find_by(id: localid)
    if local.nil?
      logger.debug "Local user (destination for posts) not found. Exiting."
      return
    end

    # Ensure that we do not move posts from active accounts.
    if ta.sign_in_count.positive?
      logger.debug "Source account is in use. Exiting."
      return
    end

    xfer_posts = ta.posts.where(community_id: cid)

    logger.info "Transfer #{xfer_posts.count} posts " \
                "from #{taid} (#{ta.username}) " \
                "to #{localid} (#{local.username})"

    if commit
      ApplicationRecord.transaction do
        xfer_posts.each do |p|
          p.reassign_user(local)
          p.remove_attribution_notice!
        end
        AuditLog.admin_audit(
          comment: "Transferred posts from TA user ##{taid} to local user ##{localid}",
          event_type: 'profile_transfer',
          related: local,
          user: User.system
        )
        DeleteUserJob.perform_later(ta, User.system, perform_spam_check: false)
        local.update(transferred_content: true)
      end
    else
      logger.info "Run with dry_run: false to make these changes."
    end
  end
end
