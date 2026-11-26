# frozen_string_literal: true

require 'application_system_test_case'
require 'helpers/system_test_helper'

class StudentsTest < ApplicationSystemTestCase
  include ActionMailer::TestHelper
  include SystemTestHelper  # Include the SystemTestHelper module here


  setup do
    @gem_record = FactoryGirl.create(:gem_record)
  end

  test 'Send student invitation email' do
    AppSettings.email_welcome_allow = true

    user = FactoryGirl.create(:user, role: User::ADMIN)
    login_as(user)
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)
    click_link('Create ETD Student Record')
    page.accept_alert

    save_screenshot
    
    assert_selector '[id^="send_invitation_email_"]', text: 'Send invitation email'

    assert has_link?('Send invitation email')
    
    click_link('Send invitation email')

    assert_selector '.alert-success', text: "Sent an invitation email to #{@gem_record.studentname}"
  end

  test 'Creating a student based on GEM Records' do
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)
    click_link('Create ETD Student Record')
    page.accept_alert
    click_link('Start this thesis')
  end

  test 'Starting a thesis' do
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)
    click_link('Create ETD Student Record')
    page.accept_alert
    click_link('Start this thesis')
    select "EMBA", from: "thesis_degree_name"
    select "Master's", from: "thesis_degree_level"
    click_button('Create Thesis')
    assert_selector "a", text: @gem_record.studentname
  end

  test 'Editing a student' do
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)
    click_link('Create ETD Student Record')
    page.accept_alert
    click_link('Make changes')

    fill_in('Email *', with: "test@test.com")
    fill_in('Name *', with: "#{@gem_record.studentname} (test)")
    click_button('Update Student')

    # Wait for the redirect to finish before querying nodes from the new document.
    assert_current_path %r{\A/students/\d+\z}
    assert_selector 'p', text: "test@test.com", visible: true
    assert_selector 'h1', text: "#{@gem_record.studentname} (test)", visible: true
  end

  test 'Gem Record has committee members' do
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)

    assert_selector "td", text: "Committee Members"
    if @gem_record.committee_members.count > 1
      @gem_record.committee_members.each do |committee_member|
        assert_selector "p", text: committee_member.full_name
      end
    end
  end

  test 'Create a new thesis and add/remove a committee member' do
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)
    click_link('Create ETD Student Record')
    page.accept_alert
    click_link('Start this thesis')
    select "EMBA", from: "thesis_degree_name"
    select "Master's", from: "thesis_degree_level"
    #click_link('Add Committee Member')
    #click_link('Remove')
    click_button('Create Thesis')
    assert_selector '.alert-success', text: 'Thesis successfully created.'
    # page.accept_alert
  end

  test 'Log in as Student and add a thesis' do
    @thesis = FactoryGirl.create(:thesis)
    login_as(@thesis.student)
    visit root_url
    fill_in('Non-YorkU Email Address', with: Faker::Internet.email)
    click_button('Continue')
    find('#select_subjects_11_chosen a.chosen-default').click
    first('#select_subjects_11_chosen .active-result').click
    click_link('Continue') #update
    click_link('Continue') #upload
    assert_selector '.alert-warning', text: 'Error: Please upload a Primary Thesis File.'
    # page.accept_alert
  end

  test 'Unblock a student' do
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)
    click_link('Create ETD Student Record')
    page.accept_alert
    click_link('Unblock student')
    page.accept_alert
    assert_no_selector '.fa fa-ban text-danger'
  end

  test 'Block a student' do
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)
    click_link('Create ETD Student Record')
    page.accept_alert
    click_link('Unblock student')
    page.accept_alert
    assert_no_selector '.fa fa-ban text-danger'
    click_link('Block student')
    page.accept_alert
    assert_selector '.fa-ban'
  end

  test 'View student audit trail' do
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)
    click_link('Create ETD Student Record')
    page.accept_alert
    click_link('Audit trail')
    assert_selector "h3", text: "Audit Trail"
  end

  ## Page 1 tests
  should "display student email on thesis begin_step" do
    @thesis = FactoryGirl.create(:thesis)
    login_as(@thesis.student)
    visit root_url
    click_link("My ETD Submission")
    assert_text(/#{Regexp.escape("Hello #{@thesis.student.first_name}")}/i)
    assert_selector "h4", text: "Email", visible: :all
    assert_selector "p", text: "#{@thesis.student.email}", visible: :all
  end


  test 'Creating a thesis, pressing back and attempting to save again' do
    visit root_url
    click_link('GEM Records')
    click_link(@gem_record.studentname)
    click_link('Create ETD Student Record')
    page.accept_alert
    click_link('Start this thesis')
    select "EMBA", from: "thesis_degree_name"
    select "Master's", from: "thesis_degree_level"
    click_button('Create Thesis')
    assert_selector '.alert-success', text: 'Thesis successfully created.'
    page.go_back
    click_button('Create Thesis')
    assert_selector '.alert-warning', text: 'Unable to create thesis. Another identical thesis exists.'

    visit root_url

    thesis_elements = all('a.thesis-link')

    thesis_titles = thesis_elements.map(&:text)

    # Use a set to track seen titles and duplicates
    seen_titles = Set.new
    duplicates = []

    thesis_titles.each do |title|
      if seen_titles.include?(title)
        duplicates << title
      else
        seen_titles.add(title)
      end
    end

    assert_empty duplicates, "Duplicate thesis titles found: #{duplicates.join(', ')}"
  end

  should "display full name instead of first, middle and last name" do
    @thesis = FactoryGirl.create(:thesis)
    login_as(@thesis.student)
    visit root_url
    click_link("My ETD Submission")
    assert_text(/#{Regexp.escape("Hello #{@thesis.student.first_name}")}/i)
    assert_no_selector "input#student_first_name"
    assert_no_selector "input#student_middle_name"
    assert_no_selector "input#student_last_name"
    assert_selector "h4", text: "Full Name", visible: :all
    assert_selector "p", text: "#{@thesis.student.name}", visible: :all
  end

  should "not allow student to add committee members" do
    @thesis = FactoryGirl.create(:thesis)
    login_as(@thesis.student)
    visit root_url
    click_link("My ETD Submission")
    assert_selector "input#student_email_external"
    fill_in("Non-YorkU Email Address", with: "#{@thesis.student.username}@mailinator.com")
    click_on("Continue")

    # Ensure Add Committee Members button is not present.
    assert_no_selector '.student-view .card .card-body a.btn.btn-success', text: 'Add committee member'

    # Ensure that the close links are not present within the #committee_members section
    refute_selector("#committee_members .btn-close")

  end

  ## Page 2 and 3 tests
  should "upload primary file" do
    @thesis = FactoryGirl.create(:thesis)
    login_as(@thesis.student)
    visit root_url

    ## Page 1
    click_link("My ETD Submission")
    assert_selector "input#student_email_external"
    fill_in("Non-YorkU Email Address", with: "#{@thesis.student.username}@mailinator.com")
    click_on("Continue")

    ## Page 2: Thesis Details

    select "English", from: "thesis_language"
    fill_in "thesis_abstract", with: Faker::Lorem.paragraph

    find('#select_subjects_11_chosen a.chosen-default').click
    find('#select_subjects_11_chosen .active-result:nth-child(1)').click
    find('#select_subjects_12_chosen a.chosen-default').click
    find('#select_subjects_12_chosen .active-result:nth-child(2)').click
    find('#select_subjects_13_chosen a.chosen-default').click
    find('#select_subjects_13_chosen .active-result:nth-child(3)').click

    save_screenshot

    fill_in "thesis_keywords", with: "accounting-kw, management-kw"
    click_on("Continue")

    ## Page 3: Files and Documents

    click_on("Upload Primary Thesis File")

    assert_no_selector "p", text: "Smith_Jane_E_2014_PhD.pdf"

    attach_file("document_file", Rails.root.join('test/fixtures/files/Tony_Rich_E_2012_Phd.pdf'))
    click_button('Upload')

    assert_selector(".name", text: /\.pdf/)

    click_on("Continue")

    ## Page 4: Licence Review

    assert_text("Library and Archives Canada Licence")

    # LAC Supplementary Licence File
    assert page.has_selector?('#thesis_lac_licence_agreement', visible: true), "#thesis_lac_licence_agreement not found."
    checkbox = find('#thesis_lac_licence_agreement')
    assert_not checkbox.disabled?
    checkbox.check

    check('I agree to and I have signed LAC Form', allow_label_click: true)

    assert checkbox.checked?, "#thesis_lac_licence_agreement checkbox is not checked."


    # Yorkspace Licence
    assert page.has_selector?('#thesis_yorkspace_licence_agreement', visible: true), "#thesis_yorkspace_licence_agreement not found."
    checkbox = find('#thesis_yorkspace_licence_agreement', visible: true)
    assert_not checkbox.disabled?
    click_link('View YorkSpace Non-Exclusive Distribution Licence Agreement')
    assert page.has_selector?('#yorkspace-licence', visible: true), "#yorkspace-licence not found."
    assert page.has_selector?('#thesis_yorkspace_licence_agreement', visible: true), "#thesis_yorkspace_licence_agreement not found."
    checkbox = find('#thesis_yorkspace_licence_agreement', visible: true)
    checkbox.check

    check('I agree to YorkSpace Non-Exclusive Distribution Licence', allow_label_click: true)

    assert checkbox.checked?, "#thesis_yorkspace_licence_agreement checkbox is not checked."

    # ETD Licence
    assert page.has_selector?('#thesis_etd_licence_agreement', visible: true), "#thesis_etd_licence_agreement not found."
    checkbox = find('#thesis_etd_licence_agreement', visible: true)
    assert_not checkbox.disabled?
    click_link('View ETD Licence Agreement')
    assert page.has_selector?('#etd-licence', visible: true), "#etd-licence not found."
    assert page.has_selector?('#thesis_etd_licence_agreement', visible: true), "#thesis_etd_licence_agreement not found."
    checkbox = find('#thesis_etd_licence_agreement', visible: true)
    checkbox.check

    check('I agree to ETD Licence', allow_label_click: true)

    save_screenshot

    assert checkbox.checked?, "#thesis_etd_licence_agreement checkbox is not checked."

    # Ensure you can't go next without uploading LAC Document
    click_button("Accept and Continue")
    assert_selector(".alert-warning", text: "Please upload signed LAC licence documents.")

    click_link_or_button('Upload Licence File')
    attach_file("document_file", Rails.root.join('test/fixtures/files/Tony_Rich_E_2012_Phd.pdf'))
    click_button('Upload')

    click_button("Accept and Continue")

    ## Page 5: Submission Review
    assert_no_link('Replace')
    assert_no_link('Delete')

  end

  # End-to-end walk of the reviewed flow: licences, submit, then the embargo
  # step last. Screenshots of each stage go to tmp/e2e-embargo/ as evidence.
  test 'student submits the thesis first and then requests an embargo as the last step' do
    AppSettings.email_embargo_request_recipients = 'etd-staff@example.com'
    thesis = embargo_ready_thesis

    login_as(thesis.student)
    visit root_url
    click_link('My ETD Submission')
    fill_in('Non-YorkU Email Address', with: "#{thesis.student.username}@mailinator.com")
    click_on('Continue')
    click_on('Continue')
    find('a.next-btn[title="Continue to distribution licences"]').click

    assert_selector 'h2', text: 'Sign Copyright and Distribution Licences'
    accept_licences_and_submit
    save_embargo_evidence('1-after-submit-lands-on-embargo-step')

    assert_text 'Your thesis was submitted for review. Last step: tell us whether you need an embargo.'
    assert_selector 'h2', text: 'Embargo Request'
    assert_selector '.submission-progress [aria-current="step"]', text: /Embargo\s+request/i
    assert_equal Thesis::UNDER_REVIEW, thesis.reload.status
    choose('Yes, request an embargo')
    click_button('Save embargo choice')

    fill_embargo_request_form
    click_button('Save draft')
    assert_text 'Embargo request draft saved.'

    click_link('Upload supervisor support letter')
    within('#file_upload_modal') do
      attach_file('document_file', Rails.root.join('test/fixtures/files/Tony_Rich_E_2012_Phd.pdf'))
      click_button('Upload')
    end
    assert_selector '#request-documents .name', count: 1
    save_embargo_evidence('2-embargo-draft-after-submission')

    accept_confirm do
      click_button('Submit embargo request')
    end

    assert_selector 'h2', text: 'Thesis Submission Status'
    assert_text 'Embargo request submitted for staff review.'
    assert_selector '.text-bg-warning', text: 'Pending staff review'
    save_embargo_evidence('3-status-pending-review')

    request = thesis.embargo_requests.sole
    assert request.submitted?
    assert_enqueued_email_with StudentMailer, :embargo_submitted_email, args: [request]
    assert_enqueued_email_with EmbargoRequestMailer, :staff_submission_email, args: [request]
  ensure
    AppSettings.email_embargo_request_recipients = nil
  end

  # Reviewer report: a student fixed a bad email in the form and pressed
  # Submit without pressing Save draft. The fix was lost and the old value
  # came back. Submit must use what is in the form.
  test 'student fixes a bad email and submits without saving the draft first' do
    thesis = embargo_ready_thesis
    thesis.update_columns(status: Thesis::UNDER_REVIEW)

    login_as(thesis.student)
    visit student_view_thesis_process_path(thesis, Thesis::PROCESS_EMBARGO)
    choose('Yes, request an embargo')
    click_button('Save embargo choice')

    fill_embargo_request_form
    fill_in('Graduate program director email', with: 'test')
    fill_in('Supervisor email', with: 'test')
    click_button('Save draft')
    assert_text 'Embargo request draft saved.'

    click_link('Upload supervisor support letter')
    within('#file_upload_modal') do
      attach_file('document_file', Rails.root.join('test/fixtures/files/Tony_Rich_E_2012_Phd.pdf'))
      click_button('Upload')
    end
    assert_selector '#request-documents .name', count: 1

    fill_in('Supervisor email', with: 'test@gmail.com')
    accept_confirm do
      click_button('Submit embargo request')
    end

    assert_text '1 error prevented submission'
    assert_text 'Graduate program director email is invalid'
    assert_no_text 'Supervisor email is invalid'
    assert_field 'Supervisor email', with: 'test@gmail.com'
    assert_field 'Graduate program director email', with: 'test'
    save_embargo_evidence('7-submit-keeps-typed-values')

    fill_in('Graduate program director email', with: 'gpd@gmail.com')
    accept_confirm do
      click_button('Submit embargo request')
    end

    assert_selector 'h2', text: 'Thesis Submission Status'
    assert_text 'Embargo request submitted for staff review.'
    request = thesis.embargo_requests.sole
    assert request.submitted?
    assert_equal 'test@gmail.com', request.supervisor_email
    assert_equal 'gpd@gmail.com', request.graduate_program_director_email
    save_embargo_evidence('8-submitted-after-fixing-emails')
  end

  # Bug hunt 2026-11-26: choosing "no" after a decline hid the staff decision.
  test 'student still sees the staff decline after choosing no' do
    thesis = embargo_ready_thesis
    thesis.update_columns(status: Thesis::UNDER_REVIEW, embargo_selection: Thesis.embargo_selections[:requested])
    request = FactoryGirl.create(:submitted_embargo_request, thesis: thesis)
    request.decline(decided_by: FactoryGirl.create(:user, role: User::STAFF), decision_notes: 'Needs a signed sponsor agreement.')

    login_as(thesis.student)
    visit student_view_thesis_process_path(thesis, Thesis::PROCESS_EMBARGO)
    assert_text 'Needs a signed sponsor agreement.'
    choose('No, do not request an embargo')
    click_button('Save embargo choice')

    assert_selector 'h2', text: 'Thesis Submission Status'
    assert_text 'No embargo requested'
    assert_text 'Your earlier embargo request was declined.'
    assert_text 'Needs a signed sponsor agreement.'
    save_embargo_evidence('9-status-keeps-decline-after-no')

    visit student_view_thesis_process_path(thesis, Thesis::PROCESS_EMBARGO)
    assert_text 'Needs a signed sponsor agreement.'
  end

  test 'student says no to an embargo, then comes back after submission and starts a request' do
    thesis = embargo_ready_thesis

    login_as(thesis.student)
    visit root_url
    visit student_view_thesis_process_path(thesis, Thesis::PROCESS_REVIEW)

    assert_selector '.submission-progress [aria-current="step"]', text: /Review\s+distribution licences/i
    accept_licences_and_submit

    assert_selector '.submission-progress [aria-current="step"]', text: /Embargo\s+request/i
    choose('No, do not request an embargo')
    click_button('Save embargo choice')

    assert_selector 'h2', text: 'Thesis Submission Status'
    assert_selector 'p.bg-light', text: 'Under review'
    assert_text 'Saved: no embargo requested.'
    assert thesis.reload.embargo_not_requested?
    save_embargo_evidence('4-status-after-choosing-no')

    click_link('Request an embargo')
    assert_selector 'h2', text: 'Embargo Request'
    choose('Yes, request an embargo')
    click_button('Save embargo choice')

    assert_selector 'h3', text: 'Embargo request draft'
    assert thesis.reload.embargo_requested?
    assert_equal 1, thesis.embargo_requests.draft.count
    assert_equal Thesis::UNDER_REVIEW, thesis.status
    save_embargo_evidence('5-came-back-and-started-request')
  end

  ## Supplementary Info displays on edit/error
  should "Supplementary Info displays on edit/error" do
    @thesis = FactoryGirl.create(:thesis)

    login_as(@thesis.student)
    visit root_url

    ## Page 1
    click_link("My ETD Submission")
    assert_selector "input#student_email_external"
    fill_in("Non-YorkU Email Address", with: "#{@thesis.student.username}@mailinator.com")
    click_on("Continue")

    ## Page 2: Thesis Details
    select "English", from: "thesis_language"
    fill_in "thesis_abstract", with: Faker::Lorem.paragraph

    find('#select_subjects_11_chosen a.chosen-default').click
    first('#select_subjects_11_chosen .active-result').click
    
    click_on("Continue")

    ## Page 3: Upload Supplementary
    click_on("Upload Supplementary Thesis Files")

    # assert_no_selector("p", text: "Smith_Jane_E_2014_PhD.pdf", visible: :all)
    # assert_not(page.has_css?("p", text: "Smith_Jane_E_2014_PhD.pdf"), "Should not show 'example text' as per Spring 2024 requirements")

    ## Upload a file not accepted format. e.g. ruby .rb
    attach_file("document_file", Rails.root.join('test/factories/thesis.rb'))
    click_button('Upload')

    assert page.has_selector?('#supplementary-help-info', visible: true), "#supplementary-help-info not found."
  end



  test 'staff see a warning when a submitted thesis has no finished embargo answer' do
    thesis = embargo_ready_thesis
    thesis.update!(status: Thesis::UNDER_REVIEW, embargo_selection: :undecided)

    visit student_thesis_path(thesis.student, thesis)
    assert_selector '#embargo-staff-warning', text: 'The student has not answered the embargo question yet.'
    save_embargo_evidence('6-staff-warning-undecided')

    thesis.update!(embargo_selection: :requested)
    FactoryGirl.create(:embargo_request, thesis: thesis, status: :draft)
    visit student_thesis_path(thesis.student, thesis)
    assert_selector '#embargo-staff-warning', text: 'started an embargo request but has not submitted it'

    thesis.embargo_requests.destroy_all
    thesis.update!(embargo_selection: :not_requested)
    visit student_thesis_path(thesis.student, thesis)
    assert_no_selector '#embargo-staff-warning'
  end

  private

  def embargo_ready_thesis
    thesis = FactoryGirl.create(:thesis)
    thesis.loc_subjects << LocSubject.first
    FactoryGirl.create(:document, thesis: thesis, user: thesis.student, usage: :thesis, supplemental: false,
                                  file: Rack::Test::UploadedFile.new('test/fixtures/files/Tony_Rich_E_2012_Phd.pdf'))
    thesis
  end

  def accept_licences_and_submit
    click_link('Upload Licence File')
    within('#file_upload_modal') do
      attach_file('document_file', Rails.root.join('test/fixtures/files/pdf-document.pdf'))
      click_button('Upload')
    end
    check('I agree to and I have signed LAC Form', allow_label_click: true)
    check('I agree to YorkSpace Non-Exclusive Distribution Licence', allow_label_click: true)
    check('I agree to ETD Licence', allow_label_click: true)
    click_button('Accept and Continue')

    assert_selector 'h2', text: 'Review Details for Submission'
    assert_text 'the last step asks whether you need an embargo'
    check('I certify that the content is correct')
    accept_confirm do
      click_button('I accept and submit for review')
    end
  end

  def fill_embargo_request_form
    assert_text 'Request type: New request'
    select('Approved intellectual-property confidentiality contract', from: 'Reason')
    select('12 months', from: 'Requested duration months')
    fill_in('Rationale', with: 'The sponsor agreement requires delayed publication.')
    fill_in('Contact phone', with: '416-555-0123')
    fill_in('Contact email', with: 'student@example.com')
    fill_in('Graduate program director name', with: 'Graduate Program Director')
    fill_in('Graduate program director email', with: 'gpd@example.com')
    fill_in('Supervisor name', with: 'Supervisor Name')
    fill_in('Supervisor email', with: 'supervisor@example.com')
  end

  def save_embargo_evidence(name)
    dir = Rails.root.join('tmp/e2e-embargo')
    FileUtils.mkdir_p(dir)
    page.save_screenshot(dir.join("#{name}.png").to_s)
  end
end
