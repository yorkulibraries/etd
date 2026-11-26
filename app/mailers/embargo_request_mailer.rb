# frozen_string_literal: true

# Emails for ETD staff about embargo requests. Recipients are set on the
# Settings page; nothing is sent when that setting is blank.
class EmbargoRequestMailer < ApplicationMailer
  # Accepts addresses separated by commas, semicolons or new lines, with or
  # without a display name ("ETD Staff <etd@example.com>") or "mailto:".
  def self.staff_recipients
    AppSettings.email_embargo_request_recipients.to_s.split(/[,;\n]+/)
               .flat_map { |entry| entry.include?('<') ? [bare_address(entry)] : entry.split.map { |part| bare_address(part) } }
               .select { |address| address.match?(EmbargoRequest::EMAIL_FORMAT) }
               .uniq(&:downcase)
  end

  def self.bare_address(entry)
    entry = entry.strip
    entry = entry[/<([^<>]*)>/, 1] || entry
    entry.sub(/\Amailto:/i, '').strip
  end
  private_class_method :bare_address

  def staff_submission_email(request)
    recipients = self.class.staff_recipients
    return if recipients.empty?

    @request = request
    @thesis = request.thesis
    @student = @thesis.student
    @thesis_url = student_thesis_url(@student, @thesis)

    mail to: recipients, subject: "New ETD embargo request from #{@student.name}"
  end
end
