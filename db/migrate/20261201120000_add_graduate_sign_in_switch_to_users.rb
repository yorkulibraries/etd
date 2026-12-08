# frozen_string_literal: true

# Graduate sign-in (Google or an emailed code) is off for each student until an
# administrator or manager turns it on after checking the student's identity.
# Records who turned it on and when; the change history is kept by audited.
class AddGraduateSignInSwitchToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :graduate_sign_in_enabled_at, :datetime
    add_column :users, :graduate_sign_in_enabled_by_id, :integer
    add_index :users, :graduate_sign_in_enabled_by_id
    # SQLite (tests, local) would rebuild the users table to add this, and the
    # rebuild cascades into graduate_email_connections and deletes them.
    add_foreign_key :users, :users, column: :graduate_sign_in_enabled_by_id if connection.adapter_name == 'Mysql2'

    # Students already connected before this switch existed stay on, with no
    # staff name, so the staff page never shows "Off" above a working account.
    reversible do |direction|
      direction.up { turn_on_connected_students }
    end
  end

  # Pass the time from Rails (UTC) rather than the database clock: MySQL's
  # CURRENT_TIMESTAMP is in the server's local zone, which Rails would misread.
  def turn_on_connected_students
    execute <<~SQL.squish
      UPDATE users SET graduate_sign_in_enabled_at = #{connection.quote(Time.current.utc)}
      WHERE id IN (SELECT student_id FROM graduate_identities)
         OR id IN (SELECT student_id FROM graduate_email_connections WHERE revoked_at IS NULL)
    SQL
  end
end
