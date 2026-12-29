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

    if cid.nil? || taid.nil? || localid.nil?
      print "Required args: community_id, ta_user, local_user. Exiting. \n"
      return
    end

    com = Community.find(cid)
    RequestContext.community = com
    
    ta = User.find(taid)
    ta_cu = CommunityUser.where(user_id = taid).where(community_id = cid).first
    local = User.find(localid)
    local_cu = CommunityUser.where(user_id = localid).where(community_id = cid).first

    if ta.nil? || local.nil?
      print "Missing one or both users on target community. Exiting. \n"
      return
    end

    # Ensure that we do not move posts from active accounts.
    if ta.sign_in_count > 0
      print "Source account is in use. Exiting. \n"
      return
    end

    xfer_posts = ta.posts
    print "Transfer #{xfer_posts.count} posts from #{taid} (#{ta.username}) to #{localid} (#{local.username}) \n"

    if options[:commit]
      ApplicationRecord.transaction do
        xfer_posts.each do |p|
          p.reassign_user(local)
          p.remove_attribution_notice!
        end
        DeleteUserJob.perform_later(ta, User.find(-1), perform_spam_check: false)
        local.update(transferred_content: true)
      end
    else
      print "Run with commit: true to make these changes. \n"
    end
    
  end

end
