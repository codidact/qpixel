require 'test_helper'
require 'posts_test_helpers'

class AdvertisementControllerTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers
  include PostsTestHelpers

  test 'index should return html' do
    get :index
    assert_response(:success)
    assert_equal 'text/html', response.media_type
  end

  test 'image paths should return png' do
    [:codidact, :community, :random_question, :promoted_post].each do |path|
      get path
      assert_response(:success)
      assert_equal 'image/png', response.media_type
    end
  end

  test ':promoted_post should correctly provide anonymous access' do
    posts.each do |post|
      # see post_ad for details
      next unless post.question? || post.article?

      set_promoted_post(post, 28.days)

      try_promoted_post

      if post.can_access?(nil)
        assert_response(:success, "Expected anonymous users to have access to \"#{post.title}\"")
      else
        assert_response(:not_found, "Expected anonymous users to not have access to \"#{post.title}\"")
      end
    end
  end

  test ':promoted_post should correctly check post access' do
    promoted = posts(:question_one)
    set_promoted_post(promoted, 28.days)

    users.each do |user|
      sign_in user

      try_promoted_post

      if !user.confirmed?
        assert_response(:unauthorized)
      elsif promoted.can_access?(user)
        assert_response(:success)
      else
        assert_response(:not_found)
      end

      sign_out :user
    end
  end

  test ':specific_question for different post types' do
    { 123_456_789 => :not_found,
      posts(:question_one).id => :success,
      posts(:article_one).id => :success,
      posts(:answer_one).id => :not_found }.each do |id, status|
      try_specific_question(id)
      assert_response(status)
      if status == :success
        assert_equal 'image/png', response.media_type
      end
    end
  end

  test ':specific_question should correctly provide anonymous access' do
    posts.each do |post|
      # see post_ad for details
      next unless post.question? || post.article?

      try_specific_question(post.id)

      if post.can_access?(nil)
        assert_response(:success, "Expected anonymous users to have access to \"#{post.title}\"")
      else
        assert_response(:not_found, "Expected anonymous users to not have access to \"#{post.title}\"")
      end
    end
  end

  test ':specific_question should correctly check post access' do
    users.each do |user|
      next unless user.confirmed_at

      sign_in user

      posts.each do |post|
        # see post_ad for details
        next unless post.question? || post.article?

        try_specific_question(post.id)

        if post.can_access?(user)
          assert_response(:success, "Expected user #{user.name} to have access to \"#{post.title}\"")
        else
          assert_response(:not_found, "Expected user #{user.name} not to have access to \"#{post.title}\"")
        end
      end

      sign_out :user
    end
  end

  test ':specific_category should correctly render advertisements' do
    main_cat = categories(:main)

    @controller.clear_random_category_post_cache(main_cat)
    # :specific_category uses random post selection, so we can't easily test for different post types
    try_specific_category(main_cat.id)

    assert_response(:success)
    assert_equal 'image/png', response.media_type
  end

  test ':specific_category should correctly provide anonymous access' do
    Post.stub_any_instance(:article?, true) do
      categories.each do |category|
        # see random_post_collection for details
        next unless category.posts.undeleted.any?

        @controller.clear_random_category_post_cache(category)
        try_specific_category(category.id)

        if category.can_access?(nil)
          assert_response(:success, "Expected anonymous users to have access to \"#{category.name}\"")
        else
          assert_response(:not_found, "Expected anonymous users to not have access to \"#{category.name}\"")
        end
      end
    end
  end

  test ':specific_category should correctly check category access' do
    Post.stub_any_instance(:article?, true) do
      users.each do |user|
        next unless user.confirmed_at

        sign_in user

        categories.each do |category|
          # see random_post_collection for details
          next unless category.posts.undeleted.any?

          @controller.clear_random_category_post_cache(category)
          try_specific_category(category.id)

          if category&.can_access?(user)
            assert_response(:success, "Expected user #{user.name} to have access to \"#{category.name}\"")
          else
            assert_response(:not_found, "Expected user #{user.name} not to have access to \"#{category.name}\"")
          end
        end

        sign_out :user
      end
    end
  end

  private

  def try_promoted_post
    get :promoted_post
  end

  def try_specific_category(id)
    get :specific_category, params: { id: id, score: -1, days: 3650 }
  end

  def try_specific_question(id)
    get :specific_question, params: { id: id }
  end
end
