# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.0].define(version: 2026_12_01_120000) do
  create_table "action_text_rich_texts", charset: "utf8mb3", force: :cascade do |t|
    t.string "name", null: false
    t.text "body", size: :long
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", charset: "utf8mb3", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", charset: "utf8mb3", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", charset: "utf8mb3", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "audits", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.integer "auditable_id"
    t.string "auditable_type"
    t.integer "associated_id"
    t.string "associated_type"
    t.integer "user_id"
    t.string "user_type"
    t.string "username"
    t.string "action"
    t.text "audited_changes"
    t.integer "version", default: 0
    t.string "comment"
    t.string "remote_address"
    t.datetime "created_at", precision: nil
    t.string "request_uuid"
    t.index ["associated_type", "associated_id"], name: "associated_index"
    t.index ["auditable_type", "auditable_id"], name: "auditable_index"
    t.index ["created_at"], name: "index_audits_on_created_at"
    t.index ["request_uuid"], name: "index_audits_on_request_uuid"
    t.index ["user_id", "user_type"], name: "user_index"
  end

  create_table "committee_members", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.string "full_name"
    t.string "role"
    t.integer "thesis_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "first_name"
    t.string "last_name"
    t.integer "gem_record_id"
  end

  create_table "delayed_jobs", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.integer "priority", default: 0, null: false
    t.integer "attempts", default: 0, null: false
    t.text "handler", null: false
    t.text "last_error"
    t.datetime "run_at", precision: nil
    t.datetime "locked_at", precision: nil
    t.datetime "failed_at", precision: nil
    t.string "locked_by"
    t.string "queue"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["priority", "run_at"], name: "delayed_jobs_priority"
  end

  create_table "documents", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.integer "thesis_id"
    t.integer "user_id"
    t.boolean "supplemental"
    t.string "name"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "file"
    t.boolean "deleted", default: false
    t.integer "usage"
    t.integer "embargo_request_id"
    t.index ["embargo_request_id"], name: "index_documents_on_embargo_request_id"
    t.index ["thesis_id"], name: "index_documents_on_thesis_id"
    t.index ["user_id"], name: "index_documents_on_user_id"
  end

  create_table "dspace_deposits", charset: "utf8mb3", force: :cascade do |t|
    t.integer "thesis_id", null: false
    t.integer "export_log_id", null: false
    t.string "item_uuid", limit: 36, null: false
    t.string "sword_location"
    t.string "license_status", default: "pending", null: false
    t.datetime "license_synced_at"
    t.text "last_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "license_attempts", default: 0, null: false
    t.datetime "license_retry_at"
    t.index ["export_log_id", "thesis_id"], name: "index_dspace_deposits_on_export_log_id_and_thesis_id", unique: true
    t.index ["export_log_id"], name: "index_dspace_deposits_on_export_log_id"
    t.index ["item_uuid"], name: "index_dspace_deposits_on_item_uuid", unique: true
    t.index ["license_status", "license_retry_at"], name: "index_dspace_deposits_on_license_status_and_license_retry_at"
    t.index ["thesis_id"], name: "index_dspace_deposits_on_thesis_id"
  end

  create_table "embargo_requests", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.integer "thesis_id", null: false
    t.integer "request_type", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.integer "reason"
    t.text "rationale"
    t.integer "requested_duration_months"
    t.string "contact_phone"
    t.string "contact_email"
    t.string "graduate_program_director_name"
    t.string "graduate_program_director_email"
    t.string "supervisor_name"
    t.string "supervisor_email"
    t.datetime "submitted_at"
    t.date "approved_until"
    t.datetime "decided_at"
    t.integer "decided_by_id"
    t.text "decision_notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["decided_by_id"], name: "index_embargo_requests_on_decided_by_id"
    t.index ["submitted_at"], name: "index_embargo_requests_on_submitted_at"
    t.index ["thesis_id", "status"], name: "index_embargo_requests_on_thesis_id_and_status"
    t.index ["thesis_id"], name: "index_embargo_requests_on_thesis_id"
  end

  create_table "export_logs", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.integer "user_id"
    t.date "published_date"
    t.boolean "production_export", default: false
    t.boolean "complete_thesis", default: true
    t.boolean "publish_thesis", default: true
    t.text "theses_ids"
    t.integer "theses_count"
    t.integer "failed_count"
    t.integer "successful_count"
    t.text "failed_ids"
    t.text "successful_ids"
    t.text "output_full"
    t.text "output_error"
    t.string "job_id"
    t.string "job_status"
    t.datetime "job_started_at"
    t.datetime "job_completed_at"
    t.datetime "job_cancelled_at"
    t.integer "job_cancelled_by_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "active_slot"
    t.integer "needs_checking_count", default: 0, null: false
    t.index ["active_slot"], name: "index_export_logs_on_active_slot", unique: true
  end

  create_table "gem_records", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.string "studentname"
    t.integer "sisid"
    t.string "emailaddress"
    t.string "eventtype"
    t.date "eventdate"
    t.string "examresult"
    t.text "title"
    t.string "program"
    t.string "superv"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "seqgradevent"
    t.date "examdate"
  end

  create_table "graduate_authentication_invitations", charset: "utf8mb4", force: :cascade do |t|
    t.integer "student_id", null: false
    t.integer "approved_by_id", null: false
    t.string "provider", limit: 32, null: false
    t.string "token_digest", limit: 64, null: false
    t.datetime "expires_at", null: false
    t.datetime "consumed_at"
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["approved_by_id"], name: "index_graduate_invitations_on_approver"
    t.index ["student_id"], name: "index_graduate_invitations_on_student"
    t.index ["token_digest"], name: "index_graduate_invitations_on_digest", unique: true
  end

  create_table "graduate_email_active_addresses", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "student_id", null: false
    t.bigint "connection_id", null: false
    t.string "normalized_address", limit: 254, null: false, collation: (ActiveRecord::Base.connection.adapter_name == "Mysql2" ? "utf8mb4_bin" : nil)
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["connection_id"], name: "idx_ge_active_connection", unique: true
    t.index ["normalized_address"], name: "idx_ge_active_address", unique: true
    t.index ["student_id"], name: "idx_ge_active_addresses_student", unique: true
  end

  create_table "graduate_email_approvals", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "student_id", null: false
    t.integer "approved_by_id"
    t.string "normalized_address", limit: 254, null: false, collation: (ActiveRecord::Base.connection.adapter_name == "Mysql2" ? "utf8mb4_bin" : nil)
    t.string "token_digest", limit: 64, null: false
    t.bigint "generation", null: false
    t.datetime "expires_at", null: false
    t.datetime "consumed_at"
    t.datetime "revoked_at"
    t.bigint "replacement_of_connection_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source", limit: 16, default: "staff", null: false
    t.index ["approved_by_id"], name: "idx_ge_approvals_approved_by"
    t.index ["replacement_of_connection_id"], name: "idx_ge_approval_replacement"
    t.index ["student_id"], name: "idx_ge_approvals_student"
    t.index ["token_digest"], name: "idx_ge_approval_token", unique: true
    t.check_constraint "(`generation` > 0)", name: "graduate_email_approval_generation"
    t.check_constraint "(`source` = 'staff' and `approved_by_id` is not null) or (`source` = 'record' and `approved_by_id` is null)", name: "graduate_email_approval_source"
  end

  create_table "graduate_email_audit_events", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "student_id"
    t.integer "actor_id"
    t.bigint "connection_id"
    t.bigint "approval_id"
    t.bigint "challenge_id"
    t.string "event", limit: 32, null: false
    t.string "outcome", limit: 32, null: false
    t.bigint "generation", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "idx_ge_audit_actor"
    t.index ["approval_id"], name: "idx_ge_audit_approval"
    t.index ["challenge_id"], name: "idx_ge_audit_challenge"
    t.index ["connection_id"], name: "idx_ge_audit_connection"
    t.index ["student_id"], name: "idx_ge_audit_student"
    t.check_constraint "(`generation` > 0)", name: "graduate_email_audit_generation"
  end

  create_table "graduate_email_challenges", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "public_id", limit: 64, null: false
    t.bigint "approval_id"
    t.bigint "connection_id"
    t.integer "student_id"
    t.string "purpose", limit: 16, null: false
    t.string "browser_digest", limit: 64, null: false
    t.string "address_key", limit: 64
    t.bigint "generation", null: false
    t.datetime "expires_at", null: false
    t.string "state", limit: 16, null: false
    t.string "code_digest", limit: 64
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "claimed_at"
    t.datetime "send_authorized_at"
    t.datetime "sent_at"
    t.datetime "consumed_at"
    t.datetime "invalidated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["approval_id"], name: "idx_ge_challenge_approval"
    t.index ["browser_digest", "purpose"], name: "idx_ge_challenge_browser"
    t.index ["connection_id"], name: "idx_ge_challenge_connection"
    t.index ["expires_at"], name: "idx_ge_challenge_expiry"
    t.index ["public_id"], name: "idx_ge_challenge_public", unique: true
    t.index ["student_id"], name: "idx_ge_challenges_student"
    t.check_constraint "(((`purpose` = 'enroll') and (`approval_id` is not null) and (`connection_id` is null) and (`student_id` is not null)) or ((`purpose` = 'login') and (`approval_id` is null) and (`connection_id` is not null) and (`student_id` is not null)) or ((`purpose` = 'noop') and (`approval_id` is null) and (`connection_id` is null) and (`student_id` is null) and (`address_key` is null)))", name: "graduate_email_challenge_target"
    t.check_constraint "((`generation` > 0) and (`failed_attempts` between 0 and 5))", name: "graduate_email_challenge_counts"
    t.check_constraint "(`state` in ('queued','noop','claimed','sending','sent','failed','superseded','revoked','consumed','expired'))", name: "graduate_email_challenge_state"
  end

  create_table "graduate_email_connections", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "student_id", null: false
    t.integer "approved_by_id"
    t.string "normalized_address", limit: 254, null: false, collation: (ActiveRecord::Base.connection.adapter_name == "Mysql2" ? "utf8mb4_bin" : nil)
    t.datetime "verified_at", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source", limit: 16, default: "staff", null: false
    t.index ["approved_by_id"], name: "idx_ge_connections_approved_by"
    t.index ["student_id"], name: "idx_ge_connections_student"
    t.check_constraint "(`source` = 'staff' and `approved_by_id` is not null) or (`source` = 'record' and `approved_by_id` is null)", name: "graduate_email_connection_source"
  end

  create_table "graduate_email_controls", id: :bigint, default: nil, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "enabled", default: false, null: false
    t.bigint "generation", default: 1, null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.check_constraint "((`id` = 1) and (`generation` > 0) and (`lock_version` >= 0))", name: "graduate_email_control_singleton"
  end

  create_table "graduate_email_cooldowns", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "kind", limit: 32, null: false
    t.string "key_digest", limit: 64, null: false
    t.datetime "blocked_until", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind", "key_digest"], name: "idx_ge_cooldown_key", unique: true
    t.check_constraint "(`kind` in ('verify_address','verify_student','verify_ip'))", name: "graduate_email_cooldown_kind"
  end

  create_table "graduate_email_limit_events", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "kind", limit: 32, null: false
    t.string "key_digest", limit: 64, null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind", "key_digest", "occurred_at"], name: "idx_ge_limit_window"
    t.check_constraint "(`kind` in ('send_address','request_ip','verify_address','verify_student','verify_ip','admission_send','admission_verify'))", name: "graduate_email_limit_kind"
  end

  create_table "graduate_email_notices", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "old_connection_id", null: false
    t.bigint "replacement_connection_id", null: false
    t.string "state", limit: 16, default: "queued", null: false
    t.datetime "claimed_at"
    t.datetime "sent_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["old_connection_id"], name: "idx_ge_notice_old_connection"
    t.index ["replacement_connection_id"], name: "idx_ge_notice_replacement_connection", unique: true
    t.check_constraint "(`state` in ('queued','claimed','sent','failed'))", name: "graduate_email_notice_state"
  end

  create_table "graduate_identities", charset: "utf8mb4", force: :cascade do |t|
    t.integer "student_id", null: false
    t.integer "linked_by_id"
    t.string "provider", limit: 32, null: false
    t.string "uid", limit: 191, null: false, collation: (ActiveRecord::Base.connection.adapter_name == "Mysql2" ? "utf8mb4_bin" : nil)
    t.string "link_method", limit: 32, default: "ppy", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["linked_by_id"], name: "index_graduate_identities_on_linked_by_id"
    t.index ["provider", "uid"], name: "index_graduate_identities_on_provider_and_uid", unique: true
    t.index ["student_id", "provider"], name: "index_graduate_identities_on_student_id_and_provider", unique: true
    t.index ["student_id"], name: "index_graduate_identities_on_student_id"
  end

  create_table "graduate_sessions", charset: "utf8mb4", force: :cascade do |t|
    t.bigint "graduate_identity_id"
    t.string "token_digest", limit: 64, null: false, collation: (ActiveRecord::Base.connection.adapter_name == "Mysql2" ? "utf8mb4_bin" : nil)
    t.datetime "expires_at", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "graduate_email_connection_id"
    t.string "authentication_method", limit: 16, default: "google", null: false
    t.bigint "email_generation"
    t.index ["graduate_email_connection_id"], name: "idx_graduate_session_email"
    t.index ["graduate_identity_id"], name: "index_graduate_sessions_on_graduate_identity_id"
    t.index ["token_digest"], name: "index_graduate_sessions_on_token_digest", unique: true
    t.check_constraint "(((`authentication_method` = 'google') and (`graduate_identity_id` is not null) and (`graduate_email_connection_id` is null) and (`email_generation` is null)) or ((`authentication_method` = 'email') and (`graduate_identity_id` is null) and (`graduate_email_connection_id` is not null) and (`email_generation` is not null) and (`email_generation` > 0)))", name: "graduate_session_exclusive_method"
  end

  create_table "loc_subjects", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.string "name"
    t.string "category"
    t.integer "code"
    t.string "callnumber"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "settings", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.string "var", null: false
    t.text "value"
    t.integer "thing_id"
    t.string "thing_type", limit: 30
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["thing_type", "thing_id", "var"], name: "index_settings_on_thing_type_and_thing_id_and_var", unique: true
  end

  create_table "theses", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.text "title"
    t.string "author"
    t.string "supervisor"
    t.text "committee"
    t.integer "student_id"
    t.text "keywords"
    t.text "abstract"
    t.text "embargo"
    t.string "language"
    t.string "degree_name"
    t.string "degree_level"
    t.string "program"
    t.date "exam_date"
    t.date "published_date"
    t.string "status"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "gem_record_event_id"
    t.integer "assigned_to_id"
    t.date "student_accepted_terms_at"
    t.date "under_review_at"
    t.date "accepted_at"
    t.date "published_at"
    t.date "returned_at"
    t.boolean "embargoed", default: false
    t.datetime "embargoed_at", precision: nil
    t.integer "embargoed_by_id"
    t.text "returned_message"
    t.boolean "certify_content_correct", default: false
    t.boolean "lac_licence_agreement", default: false
    t.boolean "yorkspace_licence_agreement", default: false
    t.boolean "etd_licence_agreement", default: false
    t.text "notes"
    t.integer "embargo_selection", default: 0, null: false
    t.index ["student_id"], name: "index_theses_on_student_id"
  end

  create_table "thesis_deposit_attempts", charset: "utf8mb3", force: :cascade do |t|
    t.integer "thesis_id", null: false
    t.integer "export_log_id", null: false
    t.string "state", null: false
    t.integer "open_thesis_id"
    t.string "sword_location"
    t.string "licence_handoff"
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["export_log_id"], name: "index_thesis_deposit_attempts_on_export_log_id"
    t.index ["open_thesis_id"], name: "index_thesis_deposit_attempts_on_open_thesis_id", unique: true
    t.index ["thesis_id"], name: "index_thesis_deposit_attempts_on_thesis_id"
  end

  create_table "thesis_invitations", charset: "utf8mb4", force: :cascade do |t|
    t.integer "student_id", null: false
    t.integer "gem_record_id"
    t.integer "thesis_id"
    t.datetime "sent_at", null: false
    t.datetime "expires_at", null: false
    t.datetime "accepted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["gem_record_id"], name: "index_thesis_invitations_on_gem_record_id"
    t.index ["student_id"], name: "index_thesis_invitations_on_student_id"
    t.index ["thesis_id"], name: "index_thesis_invitations_on_thesis_id"
  end

  create_table "thesis_subjectships", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.integer "thesis_id"
    t.integer "loc_subject_id"
    t.integer "rank"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "thesis_replaced_documents", id: :integer, charset: "utf8mb4", force: :cascade do |t|
    t.integer "thesis_id", null: false
    t.integer "source_document_id"
    t.integer "replaced_by_id", null: false
    t.datetime "replaced_at", null: false
    t.boolean "supplemental", default: true, null: false
    t.integer "usage", null: false
    t.string "name"
    t.string "original_filename"
    t.string "content_type"
    t.bigint "file_size"
    t.string "file"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source_document_id"], name: "index_thesis_replaced_documents_on_source_document_id"
    t.index ["thesis_id"], name: "index_thesis_replaced_documents_on_thesis_id"
  end

  create_table "thesis_submission_documents", id: :integer, charset: "utf8mb4", force: :cascade do |t|
    t.integer "thesis_submission_version_id", null: false
    t.integer "source_document_id"
    t.boolean "supplemental", default: true, null: false
    t.integer "usage", null: false
    t.string "name"
    t.string "original_filename"
    t.string "content_type"
    t.bigint "file_size"
    t.string "file"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source_document_id"], name: "index_thesis_submission_documents_on_source_document_id"
    t.index ["thesis_submission_version_id"], name: "index_submission_documents_on_version_id"
  end

  create_table "thesis_submission_versions", id: :integer, charset: "utf8mb4", force: :cascade do |t|
    t.integer "thesis_id", null: false
    t.integer "version_number", null: false
    t.integer "submitted_by_id", null: false
    t.datetime "submitted_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["submitted_by_id"], name: "index_thesis_submission_versions_on_submitted_by_id"
    t.index ["thesis_id", "version_number"], name: "index_submission_versions_on_thesis_and_version", unique: true
    t.index ["thesis_id"], name: "index_thesis_submission_versions_on_thesis_id"
  end

  create_table "users", id: :integer, charset: "utf8mb3", force: :cascade do |t|
    t.string "username"
    t.string "name"
    t.string "type"
    t.string "email"
    t.integer "created_by_id"
    t.boolean "blocked", default: false
    t.string "role"
    t.string "sisid"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.date "invitation_sent_at"
    t.string "email_external"
    t.string "first_name"
    t.string "middle_name"
    t.string "last_name"
    t.datetime "graduate_sign_in_enabled_at"
    t.integer "graduate_sign_in_enabled_by_id"
    t.index ["graduate_sign_in_enabled_by_id"], name: "index_users_on_graduate_sign_in_enabled_by_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "documents", "embargo_requests"
  add_foreign_key "dspace_deposits", "export_logs"
  add_foreign_key "dspace_deposits", "theses"
  add_foreign_key "embargo_requests", "theses"
  add_foreign_key "embargo_requests", "users", column: "decided_by_id"
  add_foreign_key "graduate_authentication_invitations", "users", column: "approved_by_id"
  add_foreign_key "graduate_authentication_invitations", "users", column: "student_id"
  add_foreign_key "graduate_email_active_addresses", "graduate_email_connections", column: "connection_id", on_delete: :cascade
  add_foreign_key "graduate_email_active_addresses", "users", column: "student_id", on_delete: :cascade
  add_foreign_key "graduate_email_approvals", "graduate_email_connections", column: "replacement_of_connection_id", on_delete: :cascade
  add_foreign_key "graduate_email_approvals", "users", column: "approved_by_id"
  add_foreign_key "graduate_email_approvals", "users", column: "student_id", on_delete: :cascade
  add_foreign_key "graduate_email_audit_events", "graduate_email_approvals", column: "approval_id", on_delete: :nullify
  add_foreign_key "graduate_email_audit_events", "graduate_email_challenges", column: "challenge_id", on_delete: :nullify
  add_foreign_key "graduate_email_audit_events", "graduate_email_connections", column: "connection_id", on_delete: :nullify
  add_foreign_key "graduate_email_audit_events", "users", column: "actor_id", on_delete: :nullify
  add_foreign_key "graduate_email_audit_events", "users", column: "student_id", on_delete: :nullify
  add_foreign_key "graduate_email_challenges", "graduate_email_approvals", column: "approval_id", on_delete: :cascade
  add_foreign_key "graduate_email_challenges", "graduate_email_connections", column: "connection_id", on_delete: :cascade
  add_foreign_key "graduate_email_challenges", "users", column: "student_id", on_delete: :cascade
  add_foreign_key "graduate_email_connections", "users", column: "approved_by_id"
  add_foreign_key "graduate_email_connections", "users", column: "student_id", on_delete: :cascade
  add_foreign_key "graduate_email_notices", "graduate_email_connections", column: "old_connection_id", on_delete: :cascade
  add_foreign_key "graduate_email_notices", "graduate_email_connections", column: "replacement_connection_id", on_delete: :cascade
  add_foreign_key "graduate_identities", "users", column: "linked_by_id"
  add_foreign_key "graduate_identities", "users", column: "student_id"
  add_foreign_key "graduate_sessions", "graduate_email_connections", on_delete: :cascade
  add_foreign_key "graduate_sessions", "graduate_identities", on_delete: :cascade
  add_foreign_key "thesis_invitations", "gem_records"
  add_foreign_key "thesis_invitations", "theses"
  add_foreign_key "thesis_invitations", "users", column: "student_id"
  add_foreign_key "users", "users", column: "graduate_sign_in_enabled_by_id"
end
