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

ActiveRecord::Schema[8.1].define(version: 2026_12_01_095408) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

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
    t.index ["project_id", "address"], name: "index_contacts_on_project_id_and_address", unique: true
    t.index ["project_id", "organization"], name: "index_contacts_on_project_id_and_organization"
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
    t.index ["email_id"], name: "index_documents_on_email_id"
    t.index ["original_id"], name: "index_documents_on_original_id"
    t.index ["project_id", "checksum"], name: "index_documents_on_project_id_and_checksum", unique: true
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
    t.datetime "ignored_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cc_addresses"], name: "index_emails_on_cc_addresses", using: :gin
    t.index ["from_address"], name: "index_emails_on_from_address"
    t.index ["mail_account_id"], name: "index_emails_on_mail_account_id"
    t.index ["message_id"], name: "index_emails_on_message_id", unique: true
    t.index ["to_addresses"], name: "index_emails_on_to_addresses", using: :gin
    t.index ["user_id"], name: "index_emails_on_user_id"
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
    t.index ["added_by_id"], name: "index_project_emails_on_added_by_id"
    t.index ["email_id"], name: "index_project_emails_on_email_id"
    t.index ["project_id", "email_id"], name: "index_project_emails_on_project_id_and_email_id", unique: true
  end

  create_table "projects", force: :cascade do |t|
    t.string "title", null: false
    t.string "kind"
    t.string "inbound_token", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["inbound_token"], name: "index_projects_on_inbound_token", unique: true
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
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "contacts", "projects"
  add_foreign_key "documents", "documents", column: "original_id"
  add_foreign_key "documents", "emails"
  add_foreign_key "documents", "projects"
  add_foreign_key "emails", "mail_accounts"
  add_foreign_key "emails", "users"
  add_foreign_key "events", "contacts"
  add_foreign_key "events", "emails"
  add_foreign_key "events", "projects"
  add_foreign_key "mail_accounts", "users"
  add_foreign_key "memberships", "projects"
  add_foreign_key "memberships", "users"
  add_foreign_key "project_emails", "emails"
  add_foreign_key "project_emails", "projects"
  add_foreign_key "project_emails", "users", column: "added_by_id"
end
