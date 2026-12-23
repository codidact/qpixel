require 'test_helper'

class ComplaintsHelperTest < ActionView::TestCase
  test 'can_access_training? should account for the training being disabled' do
    user = users(:global_admin)

    SiteSetting['OSATrainingEnabled'] = false
    assert_not can_access_training?(user)

    SiteSetting['OSATrainingEnabled'] = true
    assert can_access_training?(user)
  end

  test 'can_access_training? should correctly check access' do
    SiteSetting['OSATrainingEnabled'] = true

    expected = {
      basic_user: false,
      moderator: true,
      admin: true,
      staff: true
    }

    expected.each_pair do |fixture, status|
      user = users(fixture)

      assert_equal status, can_access_training?(user)
    end
  end
end
