require 'test_helper'

class AvatarHelperTest < ActionView::TestCase
  include Devise::Test::ControllerHelpers

  test ':user_auto_avatar should gracefully handle invalid usernames' do
    user = User.new(id: 42, username: "\u0000\u0000\u0000\u0000")

    assert_nothing_raised do
      user_auto_avatar(256, user: user)
    end
  end
end
