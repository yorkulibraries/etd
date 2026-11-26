# frozen_string_literal: true

require 'test_helper'

class EmbargoRequestMailerTest < ActionMailer::TestCase
  teardown { AppSettings.email_embargo_request_recipients = nil }

  test 'staff alert goes to the configured staff addresses and links to the thesis without private details' do
    AppSettings.email_embargo_request_recipients = "etd-staff@example.com; fgs@example.com,\nbad-address, etd-staff@example.com"
    request = create(:submitted_embargo_request,
                     rationale: 'Confidential sponsor terms must not be disclosed.',
                     contact_phone: '416-555-0123')
    thesis = request.thesis

    mail = EmbargoRequestMailer.staff_submission_email(request)

    assert_equal ['etd-staff@example.com', 'fgs@example.com'], mail.to
    assert_equal "New ETD embargo request from #{thesis.student.name}", mail.subject
    assert_equal 'text/plain', mail.mime_type
    assert_match thesis.title, mail.body.encoded
    assert_match request.reason_label, mail.body.encoded
    assert_match %r{/students/#{thesis.student_id}/theses/#{thesis.id}}, mail.body.encoded
    assert_no_match request.rationale, mail.body.encoded
    assert_no_match request.contact_phone, mail.body.encoded
  end

  test 'staff addresses can include names, mailto and different letter case' do
    AppSettings.email_embargo_request_recipients = "ETD Staff <etd-staff@example.com>, mailto:fgs@example.com\nETD-STAFF@example.com; junk"

    assert_equal ['etd-staff@example.com', 'fgs@example.com'], EmbargoRequestMailer.staff_recipients
  end

  test 'staff alert is not sent when no staff address is configured' do
    AppSettings.email_embargo_request_recipients = ''
    request = create(:submitted_embargo_request)

    assert_no_emails { EmbargoRequestMailer.staff_submission_email(request).deliver_now }
  end
end
