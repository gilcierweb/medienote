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

ActiveRecord::Schema[8.1].define(version: 2026_12_14_053552) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "unaccent"

  create_table "access_logs", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "resource_type", null: false
    t.bigint "resource_id"
    t.string "action", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.index ["created_at"], name: "index_access_logs_on_created_at"
    t.index ["resource_type", "resource_id"], name: "index_access_logs_on_resource_type_and_resource_id"
    t.index ["user_id", "created_at"], name: "index_access_logs_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_access_logs_on_user_id"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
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

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "audits", force: :cascade do |t|
    t.integer "auditable_id"
    t.string "auditable_type"
    t.integer "associated_id"
    t.string "associated_type"
    t.integer "user_id"
    t.string "user_type"
    t.string "username"
    t.string "action"
    t.jsonb "audited_changes"
    t.integer "version", default: 0
    t.string "comment"
    t.string "remote_address"
    t.string "request_uuid"
    t.datetime "created_at"
    t.index ["associated_type", "associated_id"], name: "associated_index"
    t.index ["auditable_type", "auditable_id", "version"], name: "auditable_index"
    t.index ["created_at"], name: "index_audits_on_created_at"
    t.index ["request_uuid"], name: "index_audits_on_request_uuid"
    t.index ["user_id", "user_type"], name: "user_index"
  end

  create_table "consents", force: :cascade do |t|
    t.string "subject_type", null: false
    t.bigint "subject_id", null: false
    t.integer "purpose", null: false
    t.integer "legal_basis", null: false
    t.bigint "granted_by_id", null: false
    t.datetime "granted_at", null: false
    t.datetime "revoked_at"
    t.text "evidence"
    t.string "version"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["granted_by_id"], name: "index_consents_on_granted_by_id"
    t.index ["subject_type", "subject_id", "purpose"], name: "index_consents_on_subject_type_and_subject_id_and_purpose"
    t.index ["subject_type", "subject_id"], name: "index_consents_on_subject"
  end

  create_table "daily_record_addenda", force: :cascade do |t|
    t.bigint "daily_record_id", null: false
    t.bigint "author_id", null: false
    t.text "content", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_id"], name: "index_daily_record_addenda_on_author_id"
    t.index ["daily_record_id"], name: "index_daily_record_addenda_on_daily_record_id"
    t.check_constraint "char_length(content) >= 1 AND char_length(content) <= 10000", name: "daily_record_addenda_content_length"
  end

  create_table "daily_record_incidents", force: :cascade do |t|
    t.bigint "daily_record_id", null: false
    t.uuid "client_uuid", null: false
    t.datetime "occurred_at", null: false
    t.integer "severity", limit: 2, default: 0, null: false
    t.text "description", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_uuid"], name: "index_daily_record_incidents_on_client_uuid", unique: true
    t.index ["daily_record_id", "occurred_at"], name: "idx_on_daily_record_id_occurred_at_479349bc16"
    t.index ["daily_record_id"], name: "index_daily_record_incidents_on_daily_record_id"
    t.check_constraint "char_length(description) >= 1 AND char_length(description) <= 10000", name: "daily_record_incidents_description_length"
  end

  create_table "daily_records", force: :cascade do |t|
    t.uuid "client_uuid", null: false
    t.bigint "resident_id", null: false
    t.bigint "author_id", null: false
    t.date "recorded_on", null: false
    t.integer "status", limit: 2, default: 0, null: false
    t.integer "appetite_status", limit: 2, default: 0, null: false
    t.integer "hydration_status", limit: 2, default: 0, null: false
    t.integer "hygiene_status", limit: 2, default: 0, null: false
    t.integer "sleep_status", limit: 2, default: 0, null: false
    t.integer "mood_status", limit: 2, default: 0, null: false
    t.integer "elimination_status", limit: 2, default: 0, null: false
    t.text "general_notes"
    t.integer "diaper_count"
    t.datetime "completed_at"
    t.integer "lock_version", default: 0, null: false
    t.datetime "client_created_at"
    t.datetime "client_completed_at"
    t.datetime "synced_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "incident_notes"
    t.bigint "shift_id", null: false
    t.datetime "reopened_at"
    t.text "reopen_reason"
    t.bigint "reopened_by_id"
    t.index ["author_id"], name: "index_daily_records_on_author_id"
    t.index ["client_uuid"], name: "index_daily_records_on_client_uuid", unique: true
    t.index ["reopened_by_id"], name: "index_daily_records_on_reopened_by_id"
    t.index ["resident_id", "recorded_on", "shift_id"], name: "idx_on_resident_id_recorded_on_shift_id_bd1d977eb8", unique: true
    t.index ["resident_id"], name: "index_daily_records_on_resident_id"
    t.index ["shift_id"], name: "index_daily_records_on_shift_id"
    t.check_constraint "diaper_count IS NULL OR diaper_count >= 0", name: "daily_records_diaper_count_non_negative"
    t.check_constraint "general_notes IS NULL OR char_length(general_notes) <= 10000", name: "daily_records_general_notes_length"
    t.check_constraint "incident_notes IS NULL OR char_length(incident_notes) <= 10000", name: "daily_records_incident_notes_length"
    t.check_constraint "status = 0 AND completed_at IS NULL OR status = 1 AND completed_at IS NOT NULL", name: "daily_records_status_completed_at"
  end

  create_table "data_subject_requests", force: :cascade do |t|
    t.bigint "resident_id", null: false
    t.integer "kind", null: false
    t.integer "status", default: 0, null: false
    t.datetime "received_at", null: false
    t.datetime "responded_at"
    t.text "response_summary"
    t.bigint "handled_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["handled_by_id"], name: "index_data_subject_requests_on_handled_by_id"
    t.index ["resident_id"], name: "index_data_subject_requests_on_resident_id"
    t.index ["status", "received_at"], name: "index_data_subject_requests_on_status_and_received_at"
  end

  create_table "devices", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.uuid "device_id", null: false
    t.string "secret_digest", null: false
    t.datetime "last_used_at"
    t.datetime "expires_at", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["device_id"], name: "index_devices_on_device_id", unique: true
    t.index ["user_id", "revoked_at"], name: "index_devices_on_user_id_and_revoked_at"
  end

  create_table "family_members", force: :cascade do |t|
    t.bigint "resident_id", null: false
    t.bigint "user_id", null: false
    t.bigint "authorized_by_id", null: false
    t.integer "relationship", null: false
    t.datetime "authorized_at", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["authorized_by_id"], name: "index_family_members_on_authorized_by_id"
    t.index ["resident_id", "user_id"], name: "index_family_members_on_active_resident_and_user", unique: true, where: "(revoked_at IS NULL)"
    t.index ["resident_id"], name: "index_family_members_on_resident_id"
    t.index ["user_id"], name: "index_family_members_on_user_id"
  end

  create_table "medication_administrations", force: :cascade do |t|
    t.bigint "medication_prescription_id", null: false
    t.bigint "administered_by_id", null: false
    t.datetime "scheduled_at", null: false
    t.datetime "administered_at", null: false
    t.integer "status", limit: 2, null: false
    t.text "reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "second_check_by_id"
    t.datetime "second_checked_at"
    t.uuid "client_uuid", null: false
    t.index ["administered_by_id"], name: "index_medication_administrations_on_administered_by_id"
    t.index ["client_uuid"], name: "index_medication_administrations_on_client_uuid", unique: true
    t.index ["medication_prescription_id", "scheduled_at"], name: "index_medication_administrations_on_prescription_and_time", unique: true
    t.index ["second_check_by_id"], name: "index_medication_administrations_on_second_check_by_id"
  end

  create_table "medication_prescriptions", force: :cascade do |t|
    t.bigint "resident_id", null: false
    t.bigint "prescribed_by_id", null: false
    t.bigint "discontinued_by_id"
    t.string "name", null: false
    t.string "dose", null: false
    t.integer "route", limit: 2, null: false
    t.integer "frequency", limit: 2, null: false
    t.date "starts_on", null: false
    t.date "ends_on"
    t.text "notes"
    t.datetime "discontinued_at"
    t.text "discontinued_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "high_alert", default: false, null: false
    t.uuid "client_uuid", null: false
    t.string "source_document"
    t.index ["client_uuid"], name: "index_medication_prescriptions_on_client_uuid", unique: true
    t.index ["discontinued_by_id"], name: "index_medication_prescriptions_on_discontinued_by_id"
    t.index ["prescribed_by_id"], name: "index_medication_prescriptions_on_prescribed_by_id"
    t.index ["resident_id"], name: "index_medication_prescriptions_on_resident_id"
  end

  create_table "medication_schedules", force: :cascade do |t|
    t.bigint "medication_prescription_id", null: false
    t.time "time_of_day", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["medication_prescription_id", "time_of_day"], name: "idx_on_medication_prescription_id_time_of_day_dd32ae4003", unique: true
  end

  create_table "offline_sync_receipts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "daily_record_id"
    t.uuid "client_mutation_id", null: false
    t.string "payload_digest", null: false
    t.integer "status", limit: 2, default: 0, null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "medication_administration_id"
    t.index ["daily_record_id"], name: "index_offline_sync_receipts_on_daily_record_id"
    t.index ["medication_administration_id"], name: "index_offline_sync_receipts_on_medication_administration_id"
    t.index ["user_id", "client_mutation_id"], name: "index_offline_sync_receipts_on_user_id_and_client_mutation_id", unique: true
    t.check_constraint "num_nonnulls(daily_record_id, medication_administration_id) = 1", name: "offline_sync_receipts_exactly_one_target"
  end

  create_table "profiles", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "full_name", null: false
    t.string "phone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_profiles_on_user_id", unique: true
  end

  create_table "report_exports", force: :cascade do |t|
    t.bigint "resident_id", null: false
    t.bigint "requested_by_id", null: false
    t.date "month", null: false
    t.integer "status", limit: 2, default: 0, null: false
    t.string "error_code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["requested_by_id"], name: "index_report_exports_on_requested_by_id"
    t.index ["resident_id", "month"], name: "index_report_exports_active_on_resident_id_and_month", unique: true, where: "(status = ANY (ARRAY[0, 1]))"
    t.index ["resident_id", "month"], name: "index_report_exports_on_resident_id_and_month"
    t.index ["resident_id"], name: "index_report_exports_on_resident_id"
    t.index ["status", "created_at"], name: "index_report_exports_on_status_and_created_at"
  end

  create_table "resident_allergies", force: :cascade do |t|
    t.bigint "resident_id", null: false
    t.string "substance", null: false
    t.integer "severity", limit: 2, null: false
    t.text "reaction"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "resident_id, lower((substance)::text)", name: "index_resident_allergies_on_resident_id_and_lower_substance", unique: true
  end

  create_table "residents", force: :cascade do |t|
    t.uuid "public_uuid", null: false
    t.string "full_name", null: false
    t.date "birth_date"
    t.date "admission_on"
    t.string "room_number"
    t.integer "status", limit: 2, default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["public_uuid"], name: "index_residents_on_public_uuid", unique: true
    t.index ["status", "full_name", "id"], name: "index_residents_on_status_and_full_name_and_id"
  end

  create_table "roles", force: :cascade do |t|
    t.string "name"
    t.string "resource_type"
    t.bigint "resource_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name", "resource_type", "resource_id"], name: "index_roles_on_name_and_resource_type_and_resource_id"
    t.index ["resource_type", "resource_id"], name: "index_roles_on_resource"
  end

  create_table "shifts", force: :cascade do |t|
    t.string "name", null: false
    t.integer "position", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.time "starts_at"
    t.time "ends_at"
    t.index ["name"], name: "index_shifts_on_name", unique: true
    t.index ["position"], name: "index_shifts_on_position", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "otp_secret"
    t.boolean "otp_required_for_login", default: false, null: false
    t.bigint "otp_consumed_timestep"
    t.jsonb "otp_recovery_codes", default: [], null: false
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
  end

  create_table "users_roles", id: false, force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "role_id"
    t.index ["role_id"], name: "index_users_roles_on_role_id"
    t.index ["user_id", "role_id"], name: "index_users_roles_on_user_id_and_role_id", unique: true
    t.index ["user_id"], name: "index_users_roles_on_user_id"
  end

  add_foreign_key "access_logs", "users", on_delete: :restrict
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "consents", "users", column: "granted_by_id", on_delete: :restrict
  add_foreign_key "daily_record_addenda", "daily_records", on_delete: :restrict
  add_foreign_key "daily_record_addenda", "users", column: "author_id", on_delete: :restrict
  add_foreign_key "daily_record_incidents", "daily_records", on_delete: :restrict
  add_foreign_key "daily_records", "residents", on_delete: :restrict
  add_foreign_key "daily_records", "shifts", on_delete: :restrict
  add_foreign_key "daily_records", "users", column: "author_id", on_delete: :restrict
  add_foreign_key "daily_records", "users", column: "reopened_by_id", on_delete: :restrict
  add_foreign_key "data_subject_requests", "residents", on_delete: :restrict
  add_foreign_key "data_subject_requests", "users", column: "handled_by_id", on_delete: :restrict
  add_foreign_key "devices", "users", on_delete: :restrict
  add_foreign_key "family_members", "residents", on_delete: :restrict
  add_foreign_key "family_members", "users", column: "authorized_by_id", on_delete: :restrict
  add_foreign_key "family_members", "users", on_delete: :restrict
  add_foreign_key "medication_administrations", "medication_prescriptions", on_delete: :restrict
  add_foreign_key "medication_administrations", "users", column: "administered_by_id", on_delete: :restrict
  add_foreign_key "medication_administrations", "users", column: "second_check_by_id", on_delete: :restrict
  add_foreign_key "medication_prescriptions", "residents", on_delete: :restrict
  add_foreign_key "medication_prescriptions", "users", column: "discontinued_by_id", on_delete: :restrict
  add_foreign_key "medication_prescriptions", "users", column: "prescribed_by_id", on_delete: :restrict
  add_foreign_key "medication_schedules", "medication_prescriptions", on_delete: :restrict
  add_foreign_key "offline_sync_receipts", "daily_records", on_delete: :restrict
  add_foreign_key "offline_sync_receipts", "medication_administrations", on_delete: :restrict
  add_foreign_key "offline_sync_receipts", "users", on_delete: :restrict
  add_foreign_key "profiles", "users", on_delete: :restrict
  add_foreign_key "report_exports", "residents"
  add_foreign_key "report_exports", "users", column: "requested_by_id"
  add_foreign_key "resident_allergies", "residents", on_delete: :restrict
  add_foreign_key "users_roles", "roles", on_delete: :restrict
  add_foreign_key "users_roles", "users", on_delete: :restrict
end
