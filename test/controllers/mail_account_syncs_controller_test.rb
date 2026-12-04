require "test_helper"

class MailAccountSyncsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @account = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    sign_in @user
  end

  test "starts a synchronization of the mailbox in the background" do
    assert_enqueued_with(job: GmailSyncJob, args: [@account]) { post mail_account_sync_path(@account) }

    assert_redirected_to mail_accounts_path
    assert_match(/La synchronisation de lea@gmail.com est lancée.*Rouvrez cette fenêtre/, flash[:notice])
  end

  test "asks to link again a mailbox in error instead of synchronizing it" do
    @account.update!(status: "error")

    post mail_account_sync_path(@account)

    assert_no_enqueued_jobs only: GmailSyncJob
    assert_equal "Reliez de nouveau lea@gmail.com avant de la synchroniser.", flash[:alert]
  end

  test "keeps the mailboxes of other users out of reach" do
    other = User.create!(email: "marc@example.com", password: "Password-123!")
    theirs = other.mail_accounts.create!(provider: "gmail", address: "marc@gmail.com", status: "active")

    post mail_account_sync_path(theirs)

    assert_response :not_found
    assert_no_enqueued_jobs only: GmailSyncJob
  end
end
