require "test_helper"

class MailAccountTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "password123")
  end

  test "encrypts tokens in the database" do
    account = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active",
                                          access_token: "secret-access", refresh_token: "secret-refresh")

    raw = MailAccount.connection.select_one("SELECT access_token, refresh_token FROM mail_accounts WHERE id = #{account.id}")

    assert_not_includes raw["access_token"], "secret-access"
    assert_not_includes raw["refresh_token"], "secret-refresh"
    assert_equal "secret-access", account.reload.access_token
  end

  test "normalizes the address" do
    account = @user.mail_accounts.create!(provider: "gmail", address: "  Lea@Gmail.COM ", status: "active")

    assert_equal "lea@gmail.com", account.address
  end
end
