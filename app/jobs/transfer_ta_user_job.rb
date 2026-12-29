class TransferTaUserJob < ApplicationJob
  queue_as :default

  # Transfers posts from a TopAnswers imported user to a local user.
  # Do individually after manual verification. Default is a dry run;
  # use commit: true to really do it.
  # @param options [Hash] supports (and requires) community_id, ta_user, local_user.  Supports commit (boolean).
  def perform(**options)
    cid = options[:community_id]
    taid = options[:ta_user]
    localid = options[:local_user]

    if [cid, taid, localid].any?(&:blank?)
      print "Required args: community_id, ta_user, local_user. Exiting. \n"
      return
    end

    community = Community.find_by(id: cid)

    if community.blank?
      print "Community #{cid} is missing. Exiting."
      return
    end

    RequestContext.community = community

    ta = User.find_by(id: taid)
    if ta.nil?
      print "TA user (source for posts) not found. Exiting. \n"
      return
    end

    local = User.find_by(id: localid)
    if local.nil?
      print "Local user (destination for posts) not found. Exiting. \n"
      return
    end

    # Ensure that we do not move posts from active accounts.
    if ta.sign_in_count.positive?
      print "Source account is in use. Exiting. \n"
      return
    end

    # Note: this is not scoped by community.  Imported TA accounts only
    # exist in one community so that's fine, but do not repurpose this script
    # for other "move posts from A to B" cases without handling this.
    xfer_posts = ta.posts
    print "Transfer #{xfer_posts.count} posts from #{taid} (#{ta.username}) to #{localid} (#{local.username}) \n"

    if options[:commit]
      ApplicationRecord.transaction do
        xfer_posts.each do |p|
          p.reassign_user(local)
          p.remove_attribution_notice!
        end
        DeleteUserJob.perform_later(ta, User.system, perform_spam_check: false)
        local.update(transferred_content: true)
      end
    else
      print "Run with commit: true to make these changes. \n"
    end
  end
end
