require "test_helper"

class GmailAccountUnlinkerTest < ActiveSupport::TestCase
  include GmailTestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @account = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active",
                                           access_token: "acces", refresh_token: "rafraichissement",
                                           token_expires_at: 1.hour.from_now)
    @project = Project.create!(title: "Achat appartement")
    @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_1", name: "Appartement")
    Project.create!(title: "Prêt").project_labels.create!(mail_account: @account, gmail_label_id: "Label_2", name: "Banque")
    @other_account = @user.mail_accounts.create!(provider: "gmail", address: "lea.pro@gmail.com", status: "active")
    @project.project_labels.create!(mail_account: @other_account, gmail_label_id: "Label_9", name: "Pro")
    @email = @user.emails.create!(message_id: "<offre@example.com>", from_address: "banque@example.com",
                                  mail_account: @account)
    @project.project_emails.create!(email: @email, source: "label")
  end

  test "revokes the refresh token at Google, erases the tokens and removes the labels of this mailbox only" do
    tokens = []
    revoker = lambda { |token|
      tokens << token
      Net::HTTPOK.new("1.1", "200", "OK")
    }

    assert GmailAccountUnlinker.new(@account, revoker:).call

    assert_equal ["rafraichissement"], tokens
    @account.reload
    assert_equal "revoked", @account.status
    assert_nil @account.access_token
    assert_nil @account.refresh_token
    assert_nil @account.token_expires_at
    assert_empty @account.project_labels
    assert_equal ["Label_9"], @project.project_labels.pluck(:gmail_label_id)
  end

  test "keeps the mails already imported in their projects" do
    GmailAccountUnlinker.new(@account, revoker: ->(_) { Net::HTTPOK.new("1.1", "200", "OK") }).call

    assert_includes @project.emails, @email
    assert_equal @account, @email.reload.mail_account
  end

  test "counts a token Google already considers revoked as revoked" do
    with_google_revocation(status: "400", body: '{"error": "invalid_token"}') do
      assert GmailAccountUnlinker.new(@account).call
    end
  end

  test "unlinks the mailbox anyway when Google does not answer, and says so" do
    with_google_revocation(error: Errno::ECONNREFUSED) do
      assert_not GmailAccountUnlinker.new(@account).call
    end

    assert_equal "revoked", @account.reload.status
    assert_nil @account.refresh_token
    assert_empty @account.project_labels
  end

  test "does not call Google for a mailbox without tokens" do
    @account.update!(status: "error", access_token: nil, refresh_token: nil)
    revoker = ->(_) { flunk "Google ne doit pas être appelé" }

    assert GmailAccountUnlinker.new(@account, revoker:).call
    assert_equal "revoked", @account.reload.status
  end
end
