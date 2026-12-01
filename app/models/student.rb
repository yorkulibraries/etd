# frozen_string_literal: true

class Student < User
  attr_accessor :validate_secondary_info

  validate :secondary_information, on: :update
  validate :auto_populate_first_name, on: :create
  after_update :revoke_graduate_sessions_on_block
  belongs_to :created_by, foreign_key: 'created_by_id', class_name: 'User'
  belongs_to :graduate_sign_in_enabled_by, class_name: 'User', optional: true

  validates_presence_of :sisid
  validates_uniqueness_of :sisid
  validates_length_of :sisid, is: 9

  validate :check_email_addresses

  ALLOWED_TYPE = 'GRAD:STUDENT'

  scope :name_alpha, -> { order('name desc') }
  scope :name_alpha_reverse, -> { order('name asc') }
  scope :most_recent, -> { order('created_at desc') }
  scope :oldest, -> { order('created_at asc') }

  IMMUTABLE_THESIS_FIELDS = %w[title author supervisor committee exam_date program degree_name degree_level embargo
                               published_date id gem_record_event_id status].freeze

  has_many :theses, dependent: :destroy
  has_many :graduate_identities, dependent: :destroy
  has_many :graduate_email_approvals, dependent: :delete_all
  has_many :graduate_email_connections, dependent: :delete_all
  has_many :graduate_email_active_addresses, dependent: :delete_all
  has_many :graduate_email_challenges, dependent: :delete_all
  has_many :graduate_authentication_invitations, dependent: :destroy
  has_many :thesis_invitations, dependent: :delete_all

  # The email sign-in address in use now (removed ones are kept for history).
  def active_graduate_email_connection
    graduate_email_connections.where(revoked_at: nil).order(:id).last
  end

  audited
  has_associated_audits

  paginates_per 25

  def check_email_addresses
    return if email.nil?

    email.split(/[\s,]+/).each do |address|
      unless address =~ /\A([^@\s]+)@((?:[-a-z0-9]+\.)+[a-z]{2,})\Z/i
        errors.add(:email, "are invalid because of #{address} email")
      end
    end
  end

  def display_name
    name
  end

  def accept_active_invitations!(at: Time.current)
    thesis_invitations.where(accepted_at: nil)
                      .where('sent_at <= ? AND expires_at >= ?', at, at)
                      .update_all(accepted_at: at, updated_at: at)
  end

  ### Finders
  def self.find_by_sisid_or_name(query)
    where('sisid = ? or name LIKE ?', query, "%#{query}%")
  end

  def auto_populate_first_name
    self.first_name = name
  end

  def secondary_information
    return unless validate_secondary_info

    validates_presence_of :first_name
    validates_presence_of :email_external

    if email_external.present?
      email_external.split(/[\s,]+/).each do |address|
        unless address =~ /\A([^@\s]+)@((?:[-a-z0-9]+\.)+[a-z]{2,})\Z/i
          errors.add(:email_external, "are invalid because of #{address} email")
        end
    
        if address.include?('yorku.ca')
          errors.add(:email_external, "cannot be a yorku.ca domain. Please add an external email.")
        end
      end
    end

  end

  private

  def revoke_graduate_sessions_on_block
    GraduateEmail::Revocation.for_student_locked!(student_id: id) if saved_change_to_blocked? && blocked?
  end
end
