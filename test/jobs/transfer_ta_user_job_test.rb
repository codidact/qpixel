require 'test_helper'

class TransferTaUserJobTest < ActiveJob::TestCase
  test 'should dry-run job without changing data' do

    ta_user = users(:ta_import)
    new_user = users(:basic_user)
    com = communities(:sample)

    ta_posts_count = ta_user.posts.count
    new_updated = new_user.updated_at
  
    perform_enqueued_jobs do
      TransferTaUserJob.perform_later(community_id: com.id, ta_user: ta_user.id, local_user: new_user.id)
    end    

    ta_user.reload
    new_user.reload

    assert_performed_jobs 1
    assert_equal ta_posts_count, ta_user.posts.count
    # Job modifies the receiving user to record the transferred content
    assert_equal new_updated, new_user.updated_at
    
  end


  test 'should transfer posts' do
    ta_user = users(:ta_import)
    new_user = users(:basic_user)
    com = communities(:sample)

    ta_posts_count = ta_user.posts.count
    new_posts_count = new_user.posts.count
    post = ta_user.posts.first
    
    perform_enqueued_jobs do
      TransferTaUserJob.perform_later(community_id: com.id, ta_user: ta_user.id, local_user: new_user.id, dry_run: false )
    end

    ta_user.reload
    new_user.reload
    post.reload

    assert_equal 0, ta_user.posts.count
    assert_equal (ta_posts_count + new_posts_count), new_user.posts.count
    assert_equal post.user_id, new_user.id
    assert ta_user.deleted?
  end

  test 'should reject transfer from non-imported user' do
    user1 = users(:standard_user)
    user2 = users(:basic_user)
    com = communities(:sample)

    user2_update = user2.updated_at
    
    perform_enqueued_jobs do
      TransferTaUserJob.perform_later(community_id: com.id, ta_user: user1.id, local_user: user2.id, dry_run: false )
    end

    user1.reload
    user2.reload

    assert_equal user2_update, user2.updated_at
    
  end

  test 'should remove attribution values from transferred posts' do
    ta_user = users(:ta_import)
    new_user = users(:basic_user)
    com = communities(:sample)

    post = ta_user.posts.first

    perform_enqueued_jobs do
      TransferTaUserJob.perform_later(community_id: com.id, ta_user: ta_user.id, local_user: new_user.id, dry_run: false)
    end    

    post.reload

    assert_not post.att_source
    assert_not post.att_license_name
    assert_not post.att_license_link
  end
  
end
