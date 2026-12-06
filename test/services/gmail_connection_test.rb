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

  # Faux client de l'API Gmail : lève les erreurs données une à une, puis rend « labels »
  class FakeService
    attr_accessor :authorization
    attr_reader :calls

    def initialize(*errors)
      @errors = errors
      @calls = 0
    end

    def list_user_labels(_user)
      @calls += 1
      error = @errors.shift
      raise error if error

      "labels lus avec #{authorization}"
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

  test "marks the mailbox in error, without asking Google, when it has no refresh token" do
    @account.update!(refresh_token: nil, token_expires_at: 1.minute.ago)
    client = FakeTokenClient.new

    assert_raises(GmailConnection::Unavailable) { GmailConnection.new(@account, token_client: client).call }
    assert_equal "error", @account.reload.status
    assert_equal 0, client.calls
  end

  test "recognizes a withdrawn access from the body of Google's answer" do
    @account.update!(token_expires_at: 1.minute.ago)
    response = Struct.new(:body).new('{"error": "invalid_grant", "error_description": "Token has been expired or revoked."}')
    client = FakeTokenClient.new(error: Signet::AuthorizationError.new("Authorization failed.", response:))

    assert_raises(GmailConnection::Unavailable) { GmailConnection.new(@account, token_client: client).call }
    assert_equal "error", @account.reload.status
  end

  test "keeps the mailbox active when Google refuses the OAuth client of Postory itself" do
    @account.update!(token_expires_at: 1.minute.ago)
    client = FakeTokenClient.new(error: Signet::AuthorizationError.new("Authorization failed. invalid_client"))

    error = assert_raises(GmailConnection::Error) { GmailConnection.new(@account, token_client: client).call }

    assert_instance_of GmailConnection::Error, error
    assert_match(/GOOGLE_CLIENT_ID/, error.message)
    assert_equal "active", @account.reload.status
  end

  test "keeps the mailbox active when Google or the network fails while renewing the token" do
    @account.update!(token_expires_at: 1.minute.ago)

    [Signet::RemoteServerError.new("Remote server error."), Faraday::ConnectionFailed.new("Connection refused")].each do |failure|
      client = FakeTokenClient.new(error: failure)

      assert_raises(GmailConnection::Temporary) { GmailConnection.new(@account, token_client: client).call }
      assert_equal "active", @account.reload.status
    end
  end

  test "keeps the new refresh token Google sends, and the old one otherwise" do
    @account.update!(token_expires_at: 1.minute.ago)
    GmailConnection.new(@account, token_client: FakeTokenClient.new({ "access_token" => "access-2",
                                                                       "expires_in" => 3599 })).call
    assert_equal "refresh-1", @account.reload.refresh_token

    @account.update!(token_expires_at: 1.minute.ago)
    GmailConnection.new(@account, token_client: FakeTokenClient.new({ "access_token" => "access-3", "expires_in" => 3599,
                                                                       "refresh_token" => "refresh-2" })).call
    assert_equal "refresh-2", @account.reload.refresh_token
  end

  test "renews the token once and replays the request when Google refuses it" do
    service = FakeService.new(Google::Apis::AuthorizationError.new("Unauthorized"))
    service.authorization = "access-1"
    client = FakeTokenClient.new({ "access_token" => "access-2", "expires_in" => 3599 })

    result = GmailConnection.new(@account, token_client: client, service:).request { |gmail| gmail.list_user_labels("me") }

    assert_equal "labels lus avec access-2", result
    assert_equal [2, 1], [service.calls, client.calls]
    assert_equal "access-2", @account.reload.access_token
    assert_equal "active", @account.status
  end

  test "marks the mailbox in error when Google still refuses the renewed token" do
    service = FakeService.new(Google::Apis::AuthorizationError.new("Unauthorized"),
                              Google::Apis::AuthorizationError.new("Unauthorized"))
    client = FakeTokenClient.new({ "access_token" => "access-2", "expires_in" => 3599 })

    assert_raises(GmailConnection::Unavailable) do
      GmailConnection.new(@account, token_client: client, service:).request { |gmail| gmail.list_user_labels("me") }
    end
    assert_equal "error", @account.reload.status
    assert_equal 1, client.calls
  end

  test "keeps the mailbox active when Gmail is temporarily unavailable" do
    [Google::Apis::ServerError.new("Backend Error"), Google::Apis::RateLimitError.new("Rate Limit Exceeded"),
     Google::Apis::TransmissionError.new("Connection reset")].each do |failure|
      service = FakeService.new(failure)

      assert_raises(GmailConnection::Temporary) do
        GmailConnection.new(@account, service:).request { |gmail| gmail.list_user_labels("me") }
      end
      assert_equal "active", @account.reload.status
    end
  end
end
