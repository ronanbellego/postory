require "test_helper"

class GmailConnectionTest < ActiveSupport::TestCase
  # Faux client OAuth : rend la réponse donnée, ou lève l'erreur donnée, et compte ses appels
  class FakeTokenClient
    attr_reader :calls

    def initialize(response = nil, error: nil)
      @response = response
      @error = error
      @calls = 0
    end

    def fetch_access_token!
      @calls += 1
      raise @error if @error

      @response
    end
  end

  setup do
    user = User.create!(email: "lea@example.com", password: "Password-123!")
    @account = user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active",
                                          access_token: "access-1", refresh_token: "refresh-1",
                                          token_expires_at: 1.hour.from_now)
  end

  test "uses the access token while it is valid" do
    client = FakeTokenClient.new

    service = GmailConnection.new(@account, token_client: client).call

    assert_instance_of Google::Apis::GmailV1::GmailService, service
    assert_equal "access-1", service.authorization
    assert_equal 0, client.calls
  end

  test "renews an expired access token with the refresh token" do
    @account.update!(token_expires_at: 1.minute.ago)

    service = GmailConnection.new(@account, token_client: FakeTokenClient.new({ "access_token" => "access-2",
                                                                                 "expires_in" => 3599 })).call

    assert_equal "access-2", service.authorization
    assert_equal "access-2", @account.reload.access_token
    assert_in_delta 1.hour.from_now, @account.token_expires_at, 5.seconds
  end

  test "marks the mailbox in error when the access was withdrawn" do
    @account.update!(token_expires_at: 1.minute.ago)
    client = FakeTokenClient.new(error: Signet::AuthorizationError.new("invalid_grant"))

    error = assert_raises(GmailConnection::Unavailable) { GmailConnection.new(@account, token_client: client).call }

    assert_match(/lea@gmail.com n'est plus accessible/, error.message)
    assert_equal "error", @account.reload.status
  end
end
