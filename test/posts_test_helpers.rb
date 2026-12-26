module PostsTestHelpers
  extend ActiveSupport::Concern

  private

  # @param post [Post]
  # @param threshold [Duration]
  def set_promoted_post(post, threshold)
    RequestContext.redis.set('network/promoted_posts',
                             JSON.dump({ post.id.to_s => threshold.from_now.to_i }))
  end
end
