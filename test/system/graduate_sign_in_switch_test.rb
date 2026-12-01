# frozen_string_literal: true
require_relative '../support/graduate_email_browser_case'

# Graduate sign-in is off for each student until an administrator or manager
# turns it on. Ways this could go wrong, checked below in a real browser:
# - a graduate with a matching email signs in before staff turn it on
# - the staff page does not show whether it is on, or who turned it on
# - after it is on, Google or an emailed code still does not work
# - after it is off, the graduate's Google account or open session still works
# - a staff email invitation leaves it off
# - a student signed in with Passport York connects Google while it is off
# Screenshots: tmp/graduate-sign-in-switch/*.png
class GraduateSignInSwitchBrowserTest < GraduateEmailBrowserCase
  DIR = Rails.root.join('tmp/graduate-sign-in-switch')
  RECORD_ADDRESS = 'switch.graduate@example.com'
  NOT_FOUND = 'We could not sign you in with this Google account.'

  setup do
    @student.update_columns(email_external: RECORD_ADDRESS)
    @previous_test_mode = OmniAuth.config.test_mode
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: 'google_oauth2', uid: 'switch-google-subject', info: { email: RECORD_ADDRESS },
      extra: { raw_info: { 'email_verified' => true } }
    )
  end

  teardown do
    OmniAuth.config.test_mode = @previous_test_mode
    OmniAuth.config.mock_auth.clear
  end

  # Never called on a page that shows a sign-in code.
  def shot(name)
    FileUtils.mkdir_p(DIR)
    current_window.resize_to(1440, 2000)
    page.save_screenshot(DIR.join("#{name}.png").to_s)
  ensure
    current_window.resize_to(1440, 1000)
  end

  def google_sign_in
    browser_fresh_session
    visit graduate_login_path
    click_button 'Continue with Google'
  end

  def open_staff_page
    browser_fresh_session
    browser_ppy_login(@actor)
    visit staff_student_graduate_connections_path(@student)
  end

  test 'staff turn graduate sign-in on and off' do
    # Off: a matching Google email is not enough.
    google_sign_in
    assert_text NOT_FOUND
    assert_empty @student.graduate_identities
    shot('1-google-refused-while-off')

    open_staff_page
    assert_selector 'h2', text: 'Graduate sign-in: Off'
    shot('2-staff-page-off')
    check 'graduate_sign_in_identity_verified'
    click_button 'Turn on graduate sign-in'
    assert_text 'Graduate sign-in is on.'
    assert_selector 'h2', text: 'Graduate sign-in: On'
    assert_text "Turned on by #{@actor.name}"
    shot('3-staff-page-on')

    # On: Google with the email on the record connects and signs in.
    google_sign_in
    assert_current_path student_view_index_path
    assert_text 'Your Google account is now connected to your student record.'
    shot('4-google-signed-in')
    graduate_window = current_window

    # On: an emailed code to the same address also signs in.
    using_session(:email_graduate) do
      request_login(RECORD_ADDRESS)
      _, code = run_mail_worker
      assert code, 'A code was emailed'
      enter_code(code)
      assert_no_current_path '/graduate/email/verify'
      assert_current_path student_view_index_path
    end

    # Off again: everything is removed and the open Google session ends.
    using_session(:staff) do
      browser_ppy_login(@actor)
      visit staff_student_graduate_connections_path(@student)
      assert_text 'Google'
      check 'graduate_sign_in_off'
      click_button 'Turn off graduate sign-in'
      assert_text 'Graduate sign-in is off.'
      assert_selector 'h2', text: 'Graduate sign-in: Off'
      assert_text 'No graduate accounts are connected yet.'
      shot('5-staff-page-off-again')
    end
    assert_empty @student.reload.graduate_identities
    assert_not GraduateEmailConnection.where(student: @student, revoked_at: nil).exists?

    within_window(graduate_window) do
      visit student_view_index_path
      assert_no_current_path student_view_index_path
      shot('6-old-session-signed-out')
    end

    google_sign_in
    assert_text NOT_FOUND
    shot('7-google-refused-after-off')
  end

  test 'a staff email invitation turns graduate sign-in on' do
    open_staff_page
    assert_selector 'h2', text: 'Graduate sign-in: Off'
    fill_in 'Approved sign-in address', with: 'invited@example.com'
    fill_in 'Confirm approved address', with: 'invited@example.com'
    click_button 'Review address'
    check 'email_identity_verified'
    check 'email_address_confirmed'
    click_button 'Create email invitation'
    assert_selector 'h1', text: 'Share this invitation once'
    visit staff_student_graduate_connections_path(@student)
    assert_selector 'h2', text: 'Graduate sign-in: On'
    assert_text "Turned on by #{@actor.name}"
    shot('8-on-after-email-invitation')
  end

  test 'a student signed in with Passport York cannot connect Google while it is off' do
    browser_ppy_login(@student)
    visit graduate_connections_path
    assert_text 'Graduate sign-in is not set up for your record yet.'
    assert_no_button 'Connect Google'
    assert_text 'Email sign-in works once the Faculty of Graduate Studies sets up graduate sign-in for your record.'
    assert_no_text 'Signing in with a code sent to an email address on the student record connects it.'
    shot('9-student-page-off')
  end
end
