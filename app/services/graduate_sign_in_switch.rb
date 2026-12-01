# frozen_string_literal: true

# The per-student switch for graduate sign-in. While it is off, a graduate
# cannot connect Google or an emailed code on their own from an address on
# their record. Staff invitations turn it on, and so does a student who
# connects Google while signed in with Passport York.
module GraduateSignInSwitch
  class << self
    def enabled?(user)
      user.is_a?(Student) && user.graduate_sign_in_enabled_at.present?
    end

    def enable!(student:, actor:)
      student.with_lock { enable_locked!(student: student, actor: actor) }
    end

    # Caller holds the student row lock.
    def enable_locked!(student:, actor:)
      raise GraduateAuthentication::Rejected unless GraduateAuthentication.active_student?(student)
      return if enabled?(student)

      save!(student, actor, enabled_at: Time.current, enabled_by_id: actor.id)
    end

    # Turning it off removes every graduate connection, pending invitation,
    # emailed code and graduate session for this student.
    def disable!(student:, actor:)
      student.with_lock do
        GraduateEmail::Revocation.for_student_locked!(student_id: student.id)
        now = Time.current
        Audited.audit_class.as_user(actor) do
          student.graduate_authentication_invitations.where(consumed_at: nil, revoked_at: nil)
                 .find_each { |invitation| invitation.update!(revoked_at: now) }
          student.graduate_identities.each(&:destroy!)
        end
        save!(student, actor, enabled_at: nil, enabled_by_id: nil) if enabled?(student)
      end
    end

    private

    # Only these two columns change, so an unrelated old problem on the record
    # (for example a YorkU alternate email) must not stop staff.
    def save!(student, actor, enabled_at:, enabled_by_id:)
      student.graduate_sign_in_enabled_at = enabled_at
      student.graduate_sign_in_enabled_by_id = enabled_by_id
      Audited.audit_class.as_user(actor) { student.save!(validate: false) }
    end
  end
end
