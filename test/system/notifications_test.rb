require 'application_system_test_case'

class NotificationsTest < ApplicationSystemTestCase
  test 'anonymous users should not see the notifications toggle' do
    visit root_path

    assert find_inbox_toggle.blank?
  end

  test 'signed in users should be able to see notifications' do
    [:standard_user, :moderator].each do |fixture|
      user = users(fixture)
      log_in user

      visit root_path

      toggle = find_inbox_toggle
      assert toggle.present?
      toggle.click

      modal = find_inbox_modal
      assert modal.present?

      notifications.each do |notif|
        notif_elem = find_inbox_link(notif.id)
        assert_equal notif.user.same_as?(user), notif_elem.present?

        next unless notif_elem.present?

        link = notif_elem[:href]
        handle = open_new_window(:tab)

        within_window(handle) do
          visit link

          assert page.has_no_css?('.error-code') do |node|
            node.text == '404'
          end
        end
      end

      log_out
    end
  end

  private

  def find_inbox_toggle
    page.find(:css, "a.inbox-toggle[href='/users/me/notifications']")
  rescue Capybara::ElementNotFound
    nil
  end

  def find_inbox_modal
    page.find(:css, '#js-inbox')
  rescue Capybara::ElementNotFound
    nil
  end

  # @param id [Integer]
  def find_inbox_link(id)
    find(class: 'notification-link', visible: false) do |el|
      el['data-id'] == id.to_s
    end
  rescue Capybara::ElementNotFound
    nil
  end
end
