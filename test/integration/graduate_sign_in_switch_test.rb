# frozen_string_literal: true

require_relative '../support/graduate_oauth_environment'
require 'test_helper'
require_relative '../support/graduate_oauth_flow'

# Graduate sign-in is off for each student until an administrator or manager
# turns it on. Ways this could go wrong, checked here:
# - a regular staff member turns it on or off
# - it turns on without the identity check box, or for a blocked student
# - an old problem on the record (an invalid email) stops staff
# - turning it off without the confirmation box
# - turning it off leaves a Google account, invitation or session working
# - a staff Google invitation leaves the switch off (email: browser test)
# - a student turns it on themselves by connecting Google with Passport York
# - the change history does not show who turned it on or off
class GraduateSignInSwitchTest < ActionDispatch::IntegrationTest
  include GraduateOAuthFlow

  setup do
    host! '127.0.0.1:3210'
    @student = create(:student)
    @manager = create(:user, role: User::MANAGER)
    @forgery = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    OmniAuth.config.test_mode = true
    mock_provider
  end

  teardown do
    ActionController::Base.allow_forgery_protection = @forgery
    OmniAuth.config.test_mode = false
    OmniAuth.config.mock_auth.clear
    Warden.test_reset!
  end

  def turn_on(params = { identity_verified: '1' })
    get staff_student_graduate_connections_path(@student)
    post student_graduate_sign_in_path(@student), params: params.merge(authenticity_token: csrf_token)
  end

  def turn_off(params = { confirmation: '1' })
    get staff_student_graduate_connections_path(@student)
    delete student_graduate_sign_in_path(@student), params: params.merge(authenticity_token: csrf_token)
  end

  test 'a manager turns it on after the identity check and the history shows who' do
    ppy_login(@manager)
    turn_on({})
    assert_nil @student.reload.graduate_sign_in_enabled_at, 'The identity check box is required'

    turn_on
    assert_redirected_to staff_student_graduate_connections_path(@student)
    @student.reload
    assert @student.graduate_sign_in_enabled_at
    assert_equal @manager.id, @student.graduate_sign_in_enabled_by_id
    audit = @student.audits.order(:id).last
    assert_equal @manager.id, audit.user_id
    assert_includes audit.audited_changes.keys, 'graduate_sign_in_enabled_at'

    # Staff are in Toronto, so the page shows Eastern time.
    get staff_student_graduate_connections_path(@student)
    toronto = @student.graduate_sign_in_enabled_at.in_time_zone('Eastern Time (US & Canada)')
    assert_includes response.body, toronto.strftime('%B %-d, %Y at %H:%M %Z')
  end

  test 'regular staff cannot turn it on or off' do
    staff = create(:user, role: User::STAFF)
    ppy_login(staff)
    get root_path
    token = csrf_token
    post student_graduate_sign_in_path(@student), params: { identity_verified: '1', authenticity_token: token }
    assert_redirected_to unauthorized_url
    assert_nil @student.reload.graduate_sign_in_enabled_at
    @student.update_columns(graduate_sign_in_enabled_at: Time.current, graduate_sign_in_enabled_by_id: @manager.id)
    delete student_graduate_sign_in_path(@student), params: { confirmation: '1', authenticity_token: token }
    assert_redirected_to unauthorized_url
    assert @student.reload.graduate_sign_in_enabled_at
  end

  test 'it cannot be turned on for a blocked student' do
    @student.update_columns(blocked: true)
    ppy_login(@manager)
    turn_on
    assert_nil @student.reload.graduate_sign_in_enabled_at
  end

  test 'an invalid email on the record does not stop staff' do
    @student.update_columns(email: 'not an email')
    assert_not @student.reload.valid?, 'This record would fail normal validation'
    ppy_login(@manager)
    turn_on
    assert @student.reload.graduate_sign_in_enabled_at
    turn_off
    assert_nil @student.reload.graduate_sign_in_enabled_at
  end

  test 'turning it off needs the confirmation box and then removes all graduate access' do
    @student.update_columns(graduate_sign_in_enabled_at: Time.current, graduate_sign_in_enabled_by_id: @manager.id)
    identity = @student.graduate_identities.create!(provider: 'google_oauth2', uid: 'stable-google-subject',
                                                    linked_by: @student, link_method: 'record_email')
    complete_oauth
    assert_equal 'graduate_oauth', session[:auth_source]
    assert_equal 1, GraduateSession.where(graduate_identity_id: identity.id, revoked_at: nil).count
    invitation, = GraduateAuthenticationInvitation.issue!(student: @student, approved_by: @manager, provider: 'google_oauth2')

    fresh_browser
    ppy_login(@manager)
    turn_off({})
    assert @student.reload.graduate_sign_in_enabled_at, 'The confirmation box is required'

    turn_off
    assert_nil @student.reload.graduate_sign_in_enabled_at
    assert_empty @student.graduate_identities
    assert_not GraduateSession.where(graduate_identity_id: identity.id).exists?
    assert invitation.reload.revoked_at, 'Pending Google invitation is canceled'
    assert Audited.audit_class.where(auditable_type: 'GraduateIdentity', auditable_id: identity.id,
                                              action: 'destroy', user_id: @manager.id).exists?

    fresh_browser
    assert_no_difference('GraduateIdentity.count') { complete_oauth }
    assert_nil session[:user_id], 'The Google account no longer signs in'
  end

  test 'students already connected are turned on at the real time even when the database clock is not UTC' do
    require Rails.root.join('db/migrate/20261201120000_add_graduate_sign_in_switch_to_users').to_s
    GraduateIdentity.create!(student: @student, provider: 'google_oauth2', uid: 'already-connected')
    connection = ActiveRecord::Base.connection
    mysql = connection.adapter_name == 'Mysql2'
    # QA and production run MySQL on Toronto time; Rails stores and reads UTC.
    previous_zone = connection.select_value('SELECT @@session.time_zone') if mysql
    connection.execute("SET time_zone = '-05:00'") if mysql

    AddGraduateSignInSwitchToUsers.new.turn_on_connected_students

    enabled_at = @student.reload.graduate_sign_in_enabled_at
    assert_in_delta Time.current.to_f, enabled_at.to_f, 120, "Stored #{enabled_at.utc}, expected about #{Time.current.utc}"
    assert_nil @student.graduate_sign_in_enabled_by_id
  ensure
    connection.execute("SET time_zone = #{connection.quote(previous_zone)}") if mysql && previous_zone
  end

  test 'a staff Google invitation turns it on' do
    invite(@student, approver: @manager)
    @student.reload
    assert @student.graduate_sign_in_enabled_at
    assert_equal @manager.id, @student.graduate_sign_in_enabled_by_id
  end

  test 'Passport York cannot connect Google until staff turn graduate sign-in on' do
    ppy_login(@student)
    get graduate_connections_path
    assert_includes response.body, 'Graduate sign-in is not set up for your record yet.'
    assert_not_includes response.body, 'Connect Google'
    assert_no_difference('GraduateIdentity.count') { complete_oauth }
    assert_nil @student.reload.graduate_sign_in_enabled_at, 'A student cannot turn it on'

    @student.update_columns(graduate_sign_in_enabled_at: Time.current, graduate_sign_in_enabled_by_id: @manager.id)
    fresh_browser
    ppy_login(@student)
    get graduate_connections_path
    assert_includes response.body, 'Connect Google'
    assert_difference('GraduateIdentity.count', 1) { complete_oauth }
    assert_equal @manager.id, @student.reload.graduate_sign_in_enabled_by_id
  end
end
