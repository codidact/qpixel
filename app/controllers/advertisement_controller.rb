require 'rmagick'
require 'open-uri'

# Necessary due to rmagick
# noinspection RubyResolve, DuplicatedCode, RubyArgCount
class AdvertisementController < ApplicationController
  include Magick

  def index
    render layout: 'without_sidebar'
  end

  def codidact
    send_resp helpers.codidact_ad
  end

  def community
    send_resp helpers.community_ad
  end

  def specific_question
    @post = Post.unscoped.find_by(id: params[:id])

    return not_found! unless @post&.can_access?(current_user)

    post_ad(@post)
  end

  def specific_category
    @category = Category.unscoped.find(params[:id])
    @post = Rails.cache.fetch_collection "ca_random_category_post/#{params[:id]}",
                                         expires_in: 5.minutes do
      random_post_collection(@category, days: params[:days]&.to_i, score: params[:score]&.to_f)
    end.sample

    return not_found! unless @post&.can_access?(current_user)

    post_ad(@post)
  end

  def random_question
    @post = Rails.cache.fetch_collection 'ca_random_hot_post', expires_in: 5.minutes do
      random_post_collection
    end.sample

    return community if @post.nil?

    post_ad(@post)
  end

  def promoted_post
    promoted = helpers.promoted_posts

    return community if promoted.empty?

    @post = Post.unscoped.find(promoted.keys.sample)

    return not_found! unless @post&.can_access?(current_user)

    post_ad(@post)
  end

  # @param category [Category] category to clear cache for
  def clear_random_category_post_cache(category)
    Rails.cache.delete("ca_random_category_post/#{category.id}")
  end

  private

  # @param post [Post, nil] post to get an ad for
  def post_ad(post)
    if post&.question?
      send_resp helpers.question_ad(post)
    elsif post&.article?
      send_resp helpers.article_ad(post)
    else
      not_found!
    end
  end

  ##
  # Select a random top-level post for advertisement. If a category is not specified, all categories where
  # +use_for_advertisement+ is set to true will be considered. Uses HotPosts SiteSettings for score and limit settings
  # by default and looks within the last week by default, but these can be overridden with parameters.
  # @param category [Category, ActiveRecord::Collection] a single Category or collection of categories from which to
  #   find the post
  # @param days [Integer] how many days back to search within
  # @param score [Float] the minimum post score to consider
  # @param count [Integer] a maximum number of posts to query for; the final post will be randomly selected from this
  # @return [Post]
  def random_post_collection(category = nil, days: nil, score: nil, count: nil)
    if category.nil?
      category = Category.where(use_for_advertisement: true)
    end
    if days.nil?
      days = Rails.env.development? || Rails.env.test? ? 365 : 7
    end
    Post.undeleted.joins(:post_type).where(post_types: { is_top_level: true })
        .where(posts: { last_activity: days.days.ago..DateTime.now })
        .where(posts: { category: category })
        .where('posts.score > ?', score.nil? ? SiteSetting['HotPostsScoreThreshold'] : score)
        .order('posts.score DESC').limit(count.nil? ? SiteSetting['HotQuestionsCount'] : count).all
  end

  def send_resp(data)
    send_data data.to_blob, type: 'image/png', disposition: 'inline'
  end
end
