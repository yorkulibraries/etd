# frozen_string_literal: true

module Theses
  class EmbargoRequestsController < ApplicationController
    before_action :load_student_and_thesis

    def select
      authorize! :choose_embargo, @thesis
      selection = params[:embargo_selection]
      unless %w[not_requested requested].include?(selection)
        return redirect_to embargo_step_path, alert: 'Choose whether you are requesting an embargo.'
      end

      cancellation_alert = nil
      @thesis.with_lock do
        authorize! :choose_embargo, @thesis
        cancellation_alert = cancellation_alert_for(selection)
        next if cancellation_alert

        @thesis.update!(embargo_selection: selection)
        create_draft_request! if selection == 'requested'
      end

      return redirect_to embargo_step_path, alert: cancellation_alert if cancellation_alert

      if selection == 'requested'
        redirect_to embargo_step_path(anchor: 'request-form')
      else
        redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_STATUS),
                    notice: 'Saved: no embargo requested. You can come back to the embargo step until your thesis is published.'
      end
    end

    def create
      authorize! :create, @thesis.embargo_requests.build
      previous = nil
      request = nil
      saved = @thesis.with_lock do
        previous = @thesis.embargo_requests.approved.order(decided_at: :desc).first
        next false unless previous

        request = @thesis.embargo_requests.build(copied_request_attributes(previous).merge(request_type: :extension))
        authorize! :create, request
        request.save
      end
      unless previous
        return redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_STATUS),
                           alert: 'An extension requires a previously approved embargo.'
      end

      if saved
        redirect_to embargo_step_path(anchor: 'request-form')
      else
        redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_STATUS),
                    alert: request.errors.full_messages.to_sentence
      end
    end

    def update
      # The Submit button posts this same form so typed changes are not lost.
      return submit if params[:submit_request].present?

      saved = @thesis.with_lock do
        @request = @thesis.embargo_requests.find(params[:id])
        authorize! :update, @request
        @request.update(request_params)
      end
      if saved
        redirect_to embargo_step_path(anchor: 'request-documents'), notice: 'Embargo request draft saved.'
      else
        render_embargo_step
      end
    end

    def submit
      selection_alert = nil
      already_submitted = false
      submitted = @thesis.with_lock do
        @request = @thesis.embargo_requests.find(params[:id])
        if @request.submitted?
          authorize! :read, @request
          already_submitted = true
          next false
        end
        unless @thesis.embargo_requested?
          authorize! :read, @request
          selection_alert = 'Select an embargo request before submitting it.'
          next false
        end

        authorize! :submit, @request
        if params[:embargo_request].present?
          authorize! :update, @request
          next false unless @request.update(request_params)

          # Check again: the form can change the request type, and that
          # changes who may submit. Raising here rolls the update back.
          authorize! :submit, @request
        end
        @request.submit_request
      end
      return redirect_to embargo_step_path, alert: selection_alert if selection_alert
      if already_submitted
        return redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_STATUS),
                           notice: 'This embargo request was already submitted.'
      end

      if submitted
        queue_submission_emails(@request)
        redirect_to student_view_thesis_process_path(@thesis, Thesis::PROCESS_STATUS),
                    notice: 'Embargo request submitted for staff review.'
      else
        render_embargo_step
      end
    end

    def approve
      @request = @thesis.embargo_requests.find(params[:id])
      authorize! :approve, @request

      if @request.approve(decided_by: current_user, approved_until: decision_params[:approved_until])
        queue_decision_email(@request)
        redirect_to student_thesis_path(@student, @thesis), notice: 'Embargo request approved.'
      else
        redirect_to student_thesis_path(@student, @thesis), alert: @request.errors.full_messages.to_sentence
      end
    end

    def decline
      @request = @thesis.embargo_requests.find(params[:id])
      authorize! :decline, @request

      if @request.decline(decided_by: current_user, decision_notes: decision_params[:decision_notes])
        queue_decision_email(@request)
        redirect_to student_thesis_path(@student, @thesis), notice: 'Embargo request declined.'
      else
        redirect_to student_thesis_path(@student, @thesis), alert: @request.errors.full_messages.to_sentence
      end
    end

    private

    def load_student_and_thesis
      @student = Student.find(params[:student_id])
      @thesis = @student.theses.find(params[:thesis_id])
    end

    def request_params
      params.require(:embargo_request).permit(
        :reason, :rationale, :requested_duration_months,
        :contact_phone, :contact_email, :graduate_program_director_name,
        :graduate_program_director_email, :supervisor_name, :supervisor_email
      )
    end

    def queue_decision_email(request)
      StudentMailer.embargo_decision_email(request).deliver_later
    end

    def queue_submission_emails(request)
      StudentMailer.embargo_submitted_email(request).deliver_later
      EmbargoRequestMailer.staff_submission_email(request).deliver_later if EmbargoRequestMailer.staff_recipients.any?
    end

    def decision_params
      params.require(:embargo_request).permit(:approved_until, :decision_notes)
    end

    # A new draft is started the first time a student chooses "yes", and again
    # after a declined request. Approved embargoes continue through extensions.
    def create_draft_request!
      return unless @thesis.embargo_choice_open?
      return if @thesis.embargo_requests.draft.exists?

      previous = @thesis.embargo_requests.declined.order(decided_at: :desc).first
      attributes = if previous
                     copied_request_attributes(previous).merge(request_type: :new_request)
                   else
                     { request_type: :new_request, contact_email: default_contact_email,
                       supervisor_name: @thesis.supervisor }
                   end
      request = @thesis.embargo_requests.build(attributes)
      authorize! :create, request
      request.save!
    end

    def cancellation_alert_for(selection)
      return unless selection == 'not_requested'

      if @thesis.embargo_requests.submitted.exists?
        'A submitted embargo request cannot be cancelled.'
      elsif @thesis.embargo_requests.approved.exists?
        'An approved embargo cannot be cancelled.'
      end
    end

    def copied_request_attributes(previous)
      {
        reason: previous.reason,
        rationale: previous.rationale,
        requested_duration_months: previous.requested_duration_months,
        contact_phone: previous.contact_phone,
        contact_email: previous.contact_email,
        graduate_program_director_name: previous.graduate_program_director_name,
        graduate_program_director_email: previous.graduate_program_director_email,
        supervisor_name: previous.supervisor_name,
        supervisor_email: previous.supervisor_email
      }
    end

    def default_contact_email
      @student.email_external.to_s.split(/[\s,]+/).first.presence || @student.email
    end

    def embargo_step_path(anchor: nil)
      student_view_thesis_process_path(@thesis, Thesis::PROCESS_EMBARGO, anchor: anchor)
    end

    def render_embargo_step
      @embargo_request = @request
      @embargo_documents = @request.documents.not_deleted
      render 'student_view/process/embargo', status: :unprocessable_entity
    end
  end
end
