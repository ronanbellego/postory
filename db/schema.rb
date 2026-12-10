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

ActiveRecord::Schema[8.1].define(version: 2026_12_10_170000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "unaccent"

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

  create_table "contacts", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.string "address"
    t.string "name"
    t.string "organization"
    t.string "phone"
    t.string "role"
    t.string "tag"
    t.datetime "reviewed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "status", default: "accepted", null: false
    t.index ["project_id", "address"], name: "index_contacts_on_project_id_and_address", unique: true
    t.index ["project_id", "organization"], name: "index_contacts_on_project_id_and_organization"
    t.index ["project_id", "status"], name: "index_contacts_on_project_id_and_status"
  end

  create_table "document_analyses", force: :cascade do |t|
    t.bigint "document_id", null: false
    t.bigint "requested_by_id"
    t.string "status", default: "queued", null: false
    t.text "summary"
    t.jsonb "result", default: {}, null: false
    t.jsonb "context_snapshot", default: {}, null: false
    t.string "provider"
    t.string "model"
    t.string "prompt_version"
    t.datetime "started_at"
    t.datetime "completed_at"
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["document_id", "created_at"], name: "index_document_analyses_on_document_id_and_created_at"
    t.index ["document_id"], name: "index_document_analyses_on_document_id"
    t.index ["requested_by_id"], name: "index_document_analyses_on_requested_by_id"
    t.index ["status"], name: "index_document_analyses_on_status"
    t.check_constraint "status::text = ANY (ARRAY['queued'::character varying, 'running'::character varying, 'completed'::character varying, 'failed'::character varying]::text[])", name: "document_analyses_valid_status"
  end

  create_table "documents", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "email_id"
    t.bigint "original_id"
    t.string "name"
    t.string "file_type"
    t.string "tag"
    t.string "checksum"
    t.string "url"
    t.datetime "received_at"
    t.text "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "extracted_text"
    t.string "extraction_status", default: "pending", null: false
    t.text "extraction_error"
    t.datetime "extracted_at"
    t.string "status", default: "accepted", null: false
    t.index ["email_id"], name: "index_documents_on_email_id"
    t.index ["extraction_status"], name: "index_documents_on_extraction_status"
    t.index ["original_id"], name: "index_documents_on_original_id"
    t.index ["project_id", "checksum"], name: "index_documents_on_project_id_and_checksum", unique: true
    t.index ["project_id", "status"], name: "index_documents_on_project_id_and_status"
  end

  create_table "email_analyses", force: :cascade do |t|
    t.bigint "email_id", null: false
    t.bigint "requested_by_id"
    t.string "trigger_source", null: false
    t.string "status", default: "queued", null: false
    t.text "summary"
    t.jsonb "result", default: {}, null: false
    t.jsonb "context_snapshot", default: {}, null: false
    t.string "provider"
    t.string "model"
    t.string "prompt_version"
    t.datetime "started_at"
    t.datetime "completed_at"
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "project_id"
    t.index ["email_id"], name: "index_email_analyses_on_email_id"
    t.index ["project_id"], name: "index_email_analyses_on_project_id"
    t.index ["requested_by_id"], name: "index_email_analyses_on_requested_by_id"
    t.check_constraint "status::text = ANY (ARRAY['queued'::character varying, 'running'::character varying, 'completed'::character varying, 'failed'::character varying]::text[])", name: "email_analyses_valid_status"
    t.check_constraint "trigger_source::text = ANY (ARRAY['automatic'::character varying, 'manual'::character varying]::text[])", name: "email_analyses_valid_trigger_source"
  end

  create_table "emails", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "mail_account_id"
    t.string "message_id", null: false
    t.string "from_address", null: false
    t.string "from_name"
    t.string "to_addresses", default: [], array: true
    t.string "cc_addresses", default: [], array: true
    t.string "subject"
    t.text "body_text"
    t.datetime "sent_at"
    t.string "in_reply_to"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cc_addresses"], name: "index_emails_on_cc_addresses", using: :gin
    t.index ["from_address"], name: "index_emails_on_from_address"
    t.index ["mail_account_id"], name: "index_emails_on_mail_account_id"
    t.index ["message_id"], name: "index_emails_on_message_id", unique: true
    t.index ["to_addresses"], name: "index_emails_on_to_addresses", using: :gin
    t.index ["user_id"], name: "index_emails_on_user_id"
  end

  create_table "erased_messages", force: :cascade do |t|
    t.string "message_id_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id", "message_id_digest"], name: "index_erased_messages_on_user_id_and_message_id_digest", unique: true
  end

  create_table "event_changes", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.bigint "user_id"
    t.bigint "suggestion_id"
    t.bigint "email_id"
    t.string "action", null: false
    t.jsonb "field_changes", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_id"], name: "index_event_changes_on_email_id"
    t.index ["event_id"], name: "index_event_changes_on_event_id"
    t.index ["suggestion_id"], name: "index_event_changes_on_suggestion_id"
    t.index ["user_id"], name: "index_event_changes_on_user_id"
  end

  create_table "events", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "contact_id"
    t.bigint "email_id"
    t.string "kind", null: false
    t.string "phase"
    t.string "title"
    t.date "starts_on"
    t.date "ends_on"
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contact_id"], name: "index_events_on_contact_id"
    t.index ["email_id"], name: "index_events_on_email_id"
    t.index ["project_id", "kind", "starts_on"], name: "index_events_on_project_id_and_kind_and_starts_on"
    t.index ["project_id", "phase"], name: "index_events_on_project_id_and_phase"
  end

  create_table "invitations", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "project_id", null: false
    t.bigint "invited_by_id", null: false
    t.bigint "accepted_by_id"
    t.string "email", null: false
    t.string "token_digest", null: false
    t.datetime "expires_at", null: false
    t.datetime "accepted_at"
    t.index ["accepted_by_id"], name: "index_invitations_on_accepted_by_id"
    t.index ["invited_by_id"], name: "index_invitations_on_invited_by_id"
    t.index ["project_id", "email"], name: "index_invitations_on_project_id_and_email"
    t.index ["project_id"], name: "index_invitations_on_project_id"
    t.index ["token_digest"], name: "index_invitations_on_token_digest", unique: true
  end

  create_table "mail_accounts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "provider", null: false
    t.string "address", null: false
    t.text "access_token"
    t.text "refresh_token"
    t.datetime "token_expires_at"
    t.string "scopes"
    t.string "sync_cursor"
    t.datetime "last_synced_at"
    t.string "status", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "provider", "address"], name: "index_mail_accounts_on_user_id_and_provider_and_address", unique: true
  end

  create_table "mailbox_messages", force: :cascade do |t|
    t.bigint "email_id", null: false
    t.bigint "mail_account_id", null: false
    t.string "gmail_message_id", null: false
    t.string "gmail_thread_id", null: false
    t.string "label_ids", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_id"], name: "index_mailbox_messages_on_email_id"
    t.index ["label_ids"], name: "index_mailbox_messages_on_label_ids", using: :gin
    t.index ["mail_account_id", "gmail_message_id"], name: "index_mailbox_messages_on_mail_account_id_and_gmail_message_id", unique: true
    t.index ["mail_account_id", "gmail_thread_id"], name: "index_mailbox_messages_on_mail_account_id_and_gmail_thread_id"
  end

  create_table "memberships", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "project_id", null: false
    t.string "role", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["project_id"], name: "index_memberships_on_project_id"
    t.index ["user_id", "project_id"], name: "index_memberships_on_user_id_and_project_id", unique: true
  end

  create_table "project_emails", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "email_id", null: false
    t.bigint "added_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "source", default: "file", null: false
    t.datetime "removed_at"
    t.index ["added_by_id"], name: "index_project_emails_on_added_by_id"
    t.index ["email_id"], name: "index_project_emails_on_email_id"
    t.index ["project_id", "email_id"], name: "index_project_emails_on_project_id_and_email_id", unique: true
  end

  create_table "project_labels", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.bigint "mail_account_id", null: false
    t.string "gmail_label_id", null: false
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["mail_account_id"], name: "index_project_labels_on_mail_account_id"
    t.index ["project_id", "mail_account_id", "gmail_label_id"], name: "index_project_labels_uniqueness", unique: true
    t.index ["project_id"], name: "index_project_labels_on_project_id"
  end

  create_table "projects", force: :cascade do |t|
    t.string "title", null: false
    t.string "kind"
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "search_conversations", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", default: "Nouvelle conversation", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "updated_at"], name: "index_search_conversations_on_user_id_and_updated_at"
    t.index ["user_id"], name: "index_search_conversations_on_user_id"
  end

  create_table "search_messages", force: :cascade do |t|
    t.bigint "search_conversation_id", null: false
    t.string "role", null: false
    t.text "content", null: false
    t.jsonb "sources", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["search_conversation_id", "created_at"], name: "index_search_messages_on_search_conversation_id_and_created_at"
    t.index ["search_conversation_id"], name: "index_search_messages_on_search_conversation_id"
    t.check_constraint "role::text = ANY (ARRAY['user'::character varying, 'assistant'::character varying]::text[])", name: "search_messages_valid_role"
  end

  create_table "solid_cable_messages", force: :cascade do |t|
    t.binary "channel", null: false
    t.binary "payload", null: false
    t.datetime "created_at", null: false
    t.bigint "channel_hash", null: false
    t.index ["channel_hash"], name: "index_solid_cable_messages_on_channel_hash"
    t.index ["created_at"], name: "index_solid_cable_messages_on_created_at"
  end

  create_table "solid_cache_entries", force: :cascade do |t|
    t.binary "key", null: false
    t.binary "value", null: false
    t.datetime "created_at", null: false
    t.bigint "key_hash", null: false
    t.integer "byte_size", null: false
    t.index ["byte_size"], name: "index_solid_cache_entries_on_byte_size"
    t.index ["key_hash", "byte_size"], name: "index_solid_cache_entries_on_key_hash_and_byte_size"
    t.index ["key_hash"], name: "index_solid_cache_entries_on_key_hash", unique: true
  end

  create_table "solid_queue_batch_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.string "description"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_failure"
    t.text "metadata"
    t.integer "total_jobs", default: 0, null: false
    t.integer "completed_jobs", default: 0, null: false
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.datetime "failed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "batch_id"
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "suggestions", force: :cascade do |t|
    t.bigint "email_id", null: false
    t.bigint "project_id"
    t.bigint "document_id"
    t.string "kind", null: false
    t.string "status", default: "pending", null: false
    t.jsonb "payload", default: {}, null: false
    t.jsonb "evidence", default: {}, null: false
    t.decimal "confidence", precision: 5, scale: 4
    t.string "source_type", null: false
    t.jsonb "source_reference", default: {}, null: false
    t.string "fingerprint", null: false
    t.string "provider"
    t.string "model"
    t.string "prompt_version"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "email_analysis_id", null: false
    t.bigint "event_id"
    t.index ["document_id"], name: "index_suggestions_on_document_id"
    t.index ["email_analysis_id", "fingerprint"], name: "index_suggestions_on_analysis_and_fingerprint", unique: true
    t.index ["email_id"], name: "index_suggestions_on_email_id"
    t.index ["event_id"], name: "index_suggestions_on_event_id"
    t.index ["project_id", "status"], name: "index_suggestions_on_project_id_and_status"
    t.index ["project_id"], name: "index_suggestions_on_project_id"
  end

  create_table "thread_readings", force: :cascade do |t|
    t.bigint "project_id", null: false
    t.string "thread_key", null: false
    t.bigint "email_id", null: false
    t.bigint "email_analysis_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_analysis_id"], name: "index_thread_readings_on_email_analysis_id"
    t.index ["email_id"], name: "index_thread_readings_on_email_id"
    t.index ["project_id", "thread_key"], name: "index_thread_readings_on_project_id_and_thread_key", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "first_name"
    t.integer "failed_attempts", default: 0
    t.datetime "locked_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.string "unlock_token"
    t.datetime "erasing_at"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "contacts", "projects"
  add_foreign_key "document_analyses", "documents"
  add_foreign_key "document_analyses", "users", column: "requested_by_id"
  add_foreign_key "documents", "documents", column: "original_id"
  add_foreign_key "documents", "emails"
  add_foreign_key "documents", "projects"
  add_foreign_key "email_analyses", "emails"
  add_foreign_key "email_analyses", "projects"
  add_foreign_key "email_analyses", "users", column: "requested_by_id"
  add_foreign_key "emails", "mail_accounts"
  add_foreign_key "emails", "users"
  add_foreign_key "erased_messages", "users", on_delete: :cascade
  add_foreign_key "event_changes", "emails", on_delete: :nullify
  add_foreign_key "event_changes", "events", on_delete: :cascade
  add_foreign_key "event_changes", "suggestions", on_delete: :nullify
  add_foreign_key "event_changes", "users", on_delete: :nullify
  add_foreign_key "events", "contacts"
  add_foreign_key "events", "emails"
  add_foreign_key "events", "projects"
  add_foreign_key "invitations", "projects"
  add_foreign_key "invitations", "users", column: "accepted_by_id"
  add_foreign_key "invitations", "users", column: "invited_by_id"
  add_foreign_key "mail_accounts", "users"
  add_foreign_key "mailbox_messages", "emails"
  add_foreign_key "mailbox_messages", "mail_accounts"
  add_foreign_key "memberships", "projects"
  add_foreign_key "memberships", "users"
  add_foreign_key "project_emails", "emails"
  add_foreign_key "project_emails", "projects"
  add_foreign_key "project_emails", "users", column: "added_by_id"
  add_foreign_key "project_labels", "mail_accounts"
  add_foreign_key "project_labels", "projects"
  add_foreign_key "search_conversations", "users"
  add_foreign_key "search_messages", "search_conversations"
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "suggestions", "documents"
  add_foreign_key "suggestions", "email_analyses"
  add_foreign_key "suggestions", "emails"
  add_foreign_key "suggestions", "events", on_delete: :nullify
  add_foreign_key "suggestions", "projects"
  add_foreign_key "thread_readings", "email_analyses"
  add_foreign_key "thread_readings", "emails"
  add_foreign_key "thread_readings", "projects"
end
