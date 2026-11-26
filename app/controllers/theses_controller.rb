# frozen_string_literal: true

class ThesesController < ApplicationController
  load_and_authorize_resource :student
  authorize_resource :thesis, through: :student

  def organize_student_information
    @thesis = @student.theses.find(params[:id])
    authorize! :organize_student_information, @thesis
    @student.validate_secondary_info = true
    if @student.update(student_params)
      redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_UPDATE)
    else
      render 'student_view/process/begin'
    end
  end

  def index
    @theses = @student.theses
  end

  def show
    @thesis = @student.theses.find(params[:id])
    @primary_documents = @thesis.documents.not_deleted.primary
    @supplemental_documents = @thesis.documents.not_deleted.supplemental
    @licence_documents = @thesis.documents.not_deleted.licence
    @embargo_documents = @thesis.documents.not_deleted.embargo.where(embargo_request_id: nil)
    @modification_request_documents = @thesis.documents.not_deleted.modification_request
    @embargo_requests = @thesis.embargo_requests.includes(:decided_by, :documents).order(created_at: :desc)
    if current_user.role != User::STUDENT
      @submission_versions = @thesis.submission_versions.order(version_number: :desc)
      @replaced_documents = @thesis.replaced_documents.includes(:replaced_by).order(replaced_at: :desc, id: :desc)
    end
    permission = current_user.role == User::STUDENT ? :show : :read
    authorize! permission, @thesis
  end

  def new
    @thesis = Thesis.new

    @thesis.author = @student.name
    @thesis.published_date = 1.year.from_now
    return unless params[:gem_record]

    record = GemRecord.find(params[:gem_record])

    return unless record && record.sisid.to_i == @student.sisid.to_i

    @thesis.title = record.title
    @thesis.gem_record_event_id = record.seqgradevent
    @thesis.supervisor = record.superv
    @thesis.exam_date = record.examdate
    @thesis.program = record.program
    @thesis.assign_degree_name_and_level
    @thesis.committee_members = record.committee_members
  end

  def create
    @thesis = Thesis.new(thesis_params)

    if Thesis.exists?(title: @thesis.title, student: @student, degree_name: @thesis.degree_name, degree_level: @thesis.degree_level)
      flash[:alert] = "Unable to create thesis. Another identical thesis exists."
      render action: 'new'
      return
    end

    @thesis.student = @student
    @thesis.audit_comment = 'Starting a new thesis. Status: OPEN.'
    @thesis.status = Thesis::OPEN

    if @thesis.save
      tid = @thesis.id
      logger.debug "Successfully saved thesis #{tid}"
      if params[:committee_member_ids].present?
        params[:committee_member_ids].each do |committee_member_id|
          logger.debug "Finding CommitteeMember #{committee_member_id}"
          if committee_member_id.present?
            committee_member = CommitteeMember.find(committee_member_id)
            logger.debug "Assigning CommitteeMember #{committee_member_id} to Thesis #{tid}"
            committee_member.update(thesis: @thesis)
          end
        end
      end
      redirect_to [@student, @thesis], notice: 'Thesis successfully created.'
    else
      render action: 'new'
    end
  end

  def edit
    @thesis =  @student.theses.find(params[:id])
    authorize! :edit, @thesis
  end

  def update
    @thesis =  @student.theses.find(params[:id])
    @thesis.current_user = current_user # set the current_user for later validation
    logger.debug "Thesis before update: #{@thesis.pretty_inspect}"
    authorize! :update, @thesis

    @thesis.audit_comment = 'Updating thesis details.'

    # params[:thesis] = params[:thesis].reject { |p| Student::IMMUTABLE_THESIS_FIELDS.include?(p) } if current_user.role == User::STUDENT
    ## Need to check if thesis params are empty or not, if they are -> don't update
    if @thesis.update(thesis_params)
      logger.debug "Thesis after update: #{@thesis.pretty_inspect}"
      if current_user.role == User::STUDENT
        redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_UPLOAD)
      else
        redirect_to [@student, @thesis], notice: 'Successfully updated thesis.'
      end
    elsif current_user.role == User::STUDENT
      @student = current_user
      render template: 'student_view/process/update'
    else
      render action: 'edit'
    end
  end

  def destroy
    @thesis = @student.theses.find(params[:id])
    @thesis.status = Thesis::REJECTED
    @thesis.audit_comment = 'Rejecting the thesis.'
    @thesis.save
    redirect_to student_thesis_path(@student, @thesis), notice: 'Successfully rejected thesis.'
  end

  ### STATUS UPDATES ####

  def update_status
    @thesis = @student.theses.find(params[:id])

    if params[:status] && Thesis::STATUSES.include?(params[:status])
      if params[:status] == Thesis::PUBLISHED
        update_published_status
      else
        update_nonpublished_status
      end

    else
      @message = 'Status was not updated.'
    end

    redirect_to [@student, @thesis], notice: @message
  end

  def validate_active_thesis(thesis_id)
    Document.exists?(deleted: false, user_id: current_user.id, thesis_id: thesis_id, supplemental: false)
  end

  def submit_for_review
    @thesis = @student.theses.find(params[:id])
    submitted = false
    primary_file_missing = false
    error_messages = nil

    @thesis.with_lock do
      @thesis = @thesis.reload
      @thesis.current_user = current_user
      @thesis.assign_attributes(thesis_params)

      unless @thesis.valid?(:submit_for_review)
        error_messages = @thesis.errors.full_messages.join(', ')
        next
      end

      unless validate_active_thesis(@thesis.id)
        primary_file_missing = true
        next
      end

      begin
        ActiveRecord::Base.transaction do
          @thesis.update!(thesis_params)
          @thesis.create_submission_snapshot!(current_user, lock: false)
          @thesis.update!(audit_comment: 'Submitting for review.', student_accepted_terms_at: Date.today,
                          under_review_at: Date.today, status: Thesis::UNDER_REVIEW)
        end
        submitted = true
      rescue ActiveRecord::RecordInvalid, CarrierWave::UploadError, CarrierWave::IntegrityError, CarrierWave::ProcessingError,
             SystemCallError => e
        Rails.logger.error("Unable to snapshot thesis submission #{@thesis.id}: #{e.class} #{e.message}")
        error_messages = 'Unable to submit for review because the submitted files could not be preserved.'
      end
    end

    if submitted
      if @thesis.embargo_undecided?
        redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_EMBARGO),
                    notice: 'Your thesis was submitted for review. Last step: tell us whether you need an embargo.'
      else
        redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_STATUS)
      end
    elsif primary_file_missing
      redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_UPLOAD), alert: 'Please upload a Primary Thesis File.'
    else
      error_messages = 'Unable to submit thesis for review. Please try again.' if error_messages.blank?
      redirect_for_submission_error(error_messages)
    end
  end

  def validate_licence_uplaod(thesis_id)
    Document.exists?(deleted: false, user_id: current_user.id, thesis_id: thesis_id, supplemental: true, usage: :licence)
  end

  def accept_licences
    @thesis = @student.theses.find(params[:id])
    @thesis.current_user = current_user

    # Temporarily assign the attributes for validation
    @thesis.assign_attributes(thesis_params)
    @thesis.pretty_inspect

    if @thesis.valid?(:accept_licences)
      if @thesis.update(thesis_params)
        if validate_licence_uplaod(@thesis.id)
          redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_SUBMIT)
        else
          redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_REVIEW), alert: 'Please upload signed LAC licence documents.'
        end
      else
        error_messages = @thesis.errors.full_messages.join(', ')
        redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_REVIEW), alert: "#{error_messages}"
      end
    else
      error_messages = @thesis.errors.full_messages.join(', ')
      flash.now[:alert] = "#{error_messages}."
      @licence_documents = @thesis.documents.not_deleted.licence
      render 'student_view/process/review'
    end

  end

  ### THESIS ASSIGNMENT TO USERS ###
  def assign
    @thesis = @student.theses.find(params[:id])
    @user = User.active.not_students.find(params[:to])

    @thesis.audit_comment = "Assigning to #{@user.name}, by #{current_user.name}" unless @user.nil?
    @thesis.assign_to(@user)
    respond_to do |format|
      format.html { redirect_to student_thesis_path(@student, @thesis) }
      format.js
    end
  end

  def unassign
    @thesis = @student.theses.find(params[:id])
    @thesis.audit_comment = "#{current_user.name} has unassigned this thesis."
    @thesis.unassign
    respond_to do |format|
      format.html { redirect_to student_thesis_path(@student, @thesis) }
      format.js
    end
  end

  private

  def update_published_status
    notify_student = params[:notify_student].present?
    additional_recipients = params[:notify_current_user] ? [current_user.email] : []

    if @thesis.publish(notify: notify_student, additional_recipients: additional_recipients,
                       custom_message: params[:custom_message])
      @message = "Updated status to #{Thesis::STATUS_ACTIONS[@thesis.status]}."
      if notify_student
        @email_sent = "Sent to #{(additional_recipients + [@student.email]).join(', ')}."
      end
    else
      @message = 'Status was not updated.'
    end
  end

  def update_nonpublished_status
    @thesis.audit_comment = "Updating status from #{@thesis.status} to #{params[:status]}."
    old_status = @thesis.status
    @thesis.update_attribute(:status, params[:status])
    @message = "Updated status to #{Thesis::STATUS_ACTIONS[@thesis.status]}."
    @thesis.update_attribute(:under_review_at, Date.today) if params[:status] == Thesis::UNDER_REVIEW
    @thesis.update_attribute(:accepted_at, Date.today) if params[:status] == Thesis::ACCEPTED
    if params[:status] == Thesis::RETURNED
      @thesis.update(returned_at: Date.today,
                     returned_message: params[:custom_message])
    end

    return if params[:notify_student].blank?

    additional_recipients = params[:notify_current_user] ? [current_user.email] : []
    StudentMailer.status_change_email(@student, @thesis, old_status, @thesis.status, additional_recipients,
                                      params[:custom_message]).deliver_later
    additional_recipients << @student.email
    @email_sent = "Sent to #{additional_recipients.join(', ')}."
  end

  def redirect_for_submission_error(error_messages)
    message = error_messages.to_s.strip
    message = 'Unable to submit thesis for review. Please try again.' if message.empty?
    message = "#{message}." unless message.end_with?('.', '?', '!')

    redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_SUBMIT), alert: message
  end

  def student_params
    params.require(:student).permit(:name, :first_name, :middle_name, :last_name, :email_external)
  end

  # Fields the student forms send: details, subjects, licences and the
  # "content is correct" box. Everything else on a thesis is staff-only.
  STUDENT_THESIS_FIELDS = [:language, :abstract, :keywords, :certify_content_correct, :lac_licence_agreement,
                           :yorkspace_licence_agreement, :etd_licence_agreement, { loc_subject_ids: [] }].freeze

  def thesis_params
    return params.require(:thesis).permit(*STUDENT_THESIS_FIELDS) if current_user.role == User::STUDENT

    params.require(:thesis).permit(:title, :gem_record_event_id, :author, :supervisor, :student,
                                   :keywords, :embargo, :language, :degree_name, :degree_level, :program, :published_date,
                                   :exam_date, :student_id, :committee, :abstract, :assigned_to_id, :assigned_to,
                                   :student_accepted_terms_at, :under_review_at, :accepted_at, :published_at, :returned_at,
                                   :committee_members_attributes, :embargoed, :certify_content_correct, :lac_licence_agreement,
                                   :yorkspace_licence_agreement, :etd_licence_agreement, :notes,
                                   committee_members_attributes: %i[first_name last_name role id _destroy],
                                   loc_subject_ids: [])
  end
end
