require "test_helper"

class GmailAccountLinkerTest < ActiveSupport::TestCase
  READONLY = "https://www.googleapis.com/auth/gmail.readonly".freeze

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!")
  end

  test "records the Gmail mailbox with its encrypted tokens and granted scopes" do
    account = GmailAccountLinker.new(@user, auth(refresh_token: "refresh-1")).call

    assert_equal ["gmail", "lea@gmail.com", "active"], [account.provider, account.address, account.status]
    assert_equal ["access-1", "refresh-1"], [account.access_token, account.refresh_token]
    assert_equal Time.zone.at(1_800_000_000), account.token_expires_at
    assert_includes account.scopes.split, READONLY
    assert_not_includes MailAccount.connection.select_value("SELECT refresh_token FROM mail_accounts"), "refresh-1"
  end

  test "updates a mailbox linked again, keeping its refresh token when Google sends none" do
    first = GmailAccountLinker.new(@user, auth(refresh_token: "refresh-1")).call
    first.update!(status: "error")

    again = GmailAccountLinker.new(@user, auth(token: "access-2", refresh_token: nil)).call

    assert_equal first, again
    assert_equal ["access-2", "refresh-1", "active"], [again.access_token, again.refresh_token, again.status]
    assert_equal 1, @user.mail_accounts.count
  end

  test "refuses a mailbox whose mails Postory may not read" do
    assert_raises(GmailAccountLinker::MissingScope) do
      GmailAccountLinker.new(@user, auth(scope: "email openid")).call
    end
    assert_empty @user.mail_accounts
  end

  private

  def auth(token: "access-1", refresh_token: "refresh-1", scope: "email openid #{READONLY}")
    OmniAuth::AuthHash.new(provider: "google_oauth2", uid: "123", info: { email: "Lea@Gmail.com" },
                           credentials: { token:, refresh_token:, expires_at: 1_800_000_000, scope: })
  end
end
