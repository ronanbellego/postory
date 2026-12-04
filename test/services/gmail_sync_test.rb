require "test_helper"

class GmailSyncTest < ActiveSupport::TestCase
  # Fausse connexion : passe un faux client Gmail au bloc, ou lève l'erreur donnée comme le ferait GmailConnection
  class FakeConnection
    attr_reader :requests

    def initialize(error: nil)
      @error = error
      @requests = []
    end

    def request
      raise @error if @error

      service = Object.new
      requests = @requests
      service.define_singleton_method(:get_user_profile) { |user| requests << user }
      yield service
    end
  end

  setup do
    user = User.create!(email: "lea@example.com", password: "Password-123!")
    @account = user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
  end

  test "checks the access to the mailbox through the connection and notes the date of the synchronization" do
    connection = FakeConnection.new

    freeze_time do
      GmailSync.new(@account, connection:).call

      assert_equal ["me"], connection.requests
      assert_equal Time.current, @account.reload.last_synced_at
    end
  end

  test "does not note a synchronization when the access was withdrawn" do
    connection = FakeConnection.new(error: GmailConnection::Unavailable.new("plus accessible"))

    assert_raises(GmailConnection::Unavailable) { GmailSync.new(@account, connection:).call }
    assert_nil @account.reload.last_synced_at
  end
end
