# frozen_string_literal: true

class EmbargoRequest < ApplicationRecord
  TORONTO_TIME_ZONE = 'Eastern Time (US & Canada)'.freeze
  EMAIL_FORMAT = /\A([^@\s]+)@((?:[-a-z0-9]+\.)+[a-z]{2,})\z/i
  REASON_LABELS = {
    'intellectual_property_contract' => 'Approved intellectual-property confidentiality contract',
    'patent_application' => 'Public distribution would invalidate a patent application',
    'publication_contract' => 'Public distribution would invalidate a publication contract',
    'personal_safety' => "Public distribution would pose a risk to the author's personal safety"
  }.freeze

  belongs_to :thesis
  belongs_to :decided_by, class_name: 'User', optional: true
  has_many :documents

  audited associated_with: :thesis,
          only: %i[request_type status reason requested_duration_months
                   submitted_at approved_until decided_at decided_by_id]

  enum request_type: { new_request: 0, extension: 1 }
  enum status: { draft: 0, submitted: 1, approved: 2, declined: 3 }
  enum reason: {
    intellectual_property_contract: 0,
    patent_application: 1,
    publication_contract: 2,
    personal_safety: 3
  }

  STRING_FIELDS = %i[contact_phone contact_email graduate_program_director_name graduate_program_director_email
                     supervisor_name supervisor_email].freeze
  EMAIL_FIELDS = %i[contact_email graduate_program_director_email supervisor_email].freeze
  RATIONALE_MAX_LENGTH = 10_000

  before_validation :strip_email_fields

  validates :request_type, :status, presence: true
  # Limits match the MySQL columns (varchar 255, text) so long input gets a
  # message instead of a database error.
  validates(*STRING_FIELDS, length: { maximum: 255 })
  validates :rationale, length: { maximum: RATIONALE_MAX_LENGTH }
  validate :no_four_byte_characters
  validate :one_open_request_per_thesis, if: -> { draft? || submitted? }
  validate :decided_request_is_immutable, on: :update

  with_options if: :submission_requirements_apply? do
    validates :reason, :rationale, :requested_duration_months, :contact_phone, :contact_email,
              :graduate_program_director_name, :graduate_program_director_email,
              :supervisor_name, :supervisor_email, presence: true
    validates :requested_duration_months,
              numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 36 }
    validates :contact_email, :graduate_program_director_email, :supervisor_email,
              format: { with: EMAIL_FORMAT }
    validate :previous_approval_exists_for_extension
    validate :supervisor_letter_present
  end

  scope :publication_blocking, lambda { |on: EmbargoRequest.toronto_today|
    where(status: statuses[:submitted]).or(
      where(status: statuses[:approved]).where('approved_until >= ?', on)
    )
  }

  def self.toronto_today
    Time.find_zone!(TORONTO_TIME_ZONE).today
  end

  def self.reason_options
    REASON_LABELS.map { |value, label| [label, value] }
  end

  def reason_label
    REASON_LABELS.fetch(reason, reason.to_s.humanize)
  end

  def expired?(on: self.class.toronto_today)
    approved? && approved_until.present? && approved_until < on
  end

  def submit_request
    return false unless draft?

    previous_status = status
    previous_submitted_at = submitted_at
    self.status = :submitted
    self.submitted_at = Time.current

    return true if save

    self.status = previous_status
    self.submitted_at = previous_submitted_at
    false
  end

  def approve(decided_by:, approved_until:)
    decide(:approved, decided_by:, approved_until:)
  end

  def decline(decided_by:, decision_notes:)
    decide(:declined, decided_by:, decision_notes:)
  end

  def save(*args, **options, &block)
    return super unless thesis_lock_required?

    with_thesis_lock { super(*args, **options, &block) }
  end

  def save!(*args, **options, &block)
    return super unless thesis_lock_required?

    with_thesis_lock { super(*args, **options, &block) }
  end

  private

  def decide(outcome, decided_by:, approved_until: nil, decision_notes: nil)
    success = false

    with_lock do
      errors.clear
      unless submitted?
        errors.add(:base, draft? ? 'Only submitted requests can be decided.' : 'This request has already been decided.')
        next
      end

      self.decided_by = decided_by
      self.decided_at = Time.current
      self.approved_until = approved_until
      self.decision_notes = decision_notes

      if decision_valid?(outcome)
        self.status = outcome
        success = save(validate: false)
      else
        restore_attributes(%w[decided_by_id decided_at approved_until decision_notes])
      end
    end

    success
  end

  def decision_valid?(outcome)
    errors.add(:decided_by, "can't be blank") if decided_by.blank?

    if outcome == :approved
      errors.add(:approved_until, "can't be blank") if approved_until.blank?
      if approved_until.present? &&
         !(self.class.toronto_today..(self.class.toronto_today + 3.years)).cover?(approved_until)
        errors.add(:approved_until, 'must be within 36 months of the decision date')
      end
    elsif decision_notes.blank?
      errors.add(:decision_notes, "can't be blank")
    end

    errors.empty?
  end

  def decided_request_is_immutable
    return unless %w[approved declined].include?(status_in_database)
    return unless changed_attribute_names_to_save.any? { |attribute| attribute != 'updated_at' }

    errors.add(:base, 'A decided embargo request cannot be changed.')
  end

  def submission_requirements_apply?
    submitted? || validation_context == :submission
  end

  def thesis_lock_required?
    thesis_id.present? && !@thesis_lock_held
  end

  def with_thesis_lock
    self.class.transaction do
      locked_thesis = Thesis.lock.find_by(id: thesis_id)
      @thesis_lock_held = locked_thesis.present?
      yield
    ensure
      @thesis_lock_held = false
    end
  end

  def one_open_request_per_thesis
    open_statuses = [self.class.statuses[:draft], self.class.statuses[:submitted]]
    return if thesis.blank?
    return unless thesis.embargo_requests.where(status: open_statuses).where.not(id: id).exists?

    errors.add(:base, 'This thesis already has an open embargo request.')
  end

  def previous_approval_exists_for_extension
    return unless extension?
    return if thesis.embargo_requests.approved.where.not(id: id).exists?

    errors.add(:request_type, 'requires a previously approved embargo request')
  end

  def strip_email_fields
    EMAIL_FIELDS.each do |field|
      value = self[field]
      self[field] = value.strip if value.is_a?(String)
    end
  end

  # The embargo_requests table is utf8mb3 on MySQL, which cannot store emoji
  # and other 4-byte characters; saving one raises a database error.
  def no_four_byte_characters
    (STRING_FIELDS + [:rationale]).each do |field|
      value = self[field]
      next unless value.is_a?(String) && value.each_char.any? { |char| char.bytesize > 3 }

      errors.add(field, "can't include emoji or other special symbols")
    end
  end

  def supervisor_letter_present
    return if documents.not_deleted.where(usage: Document.usages[:embargo_letter]).exists?

    errors.add(:base, 'Upload a supervisor support letter before submitting the request.')
  end
end
