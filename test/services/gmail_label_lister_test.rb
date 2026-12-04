require "test_helper"

class GmailLabelListerTest < ActiveSupport::TestCase
  # Faux client de l'API Gmail : la liste des libellés, puis un appel groupé qui lit chacun d'eux
  class FakeService
    Label = Struct.new(:id, :name, :type, :threads_total, keyword_init: true)

    def initialize(labels, failing: [], unauthorized: false)
      @labels = labels
      @failing = failing
      @unauthorized = unauthorized
    end

    def list_user_labels(_user)
      raise Google::Apis::AuthorizationError, "Unauthorized" if @unauthorized

      Struct.new(:labels).new(@labels.map { |label| label.dup.tap { |copy| copy.threads_total = nil } })
    end

    def batch
      yield self
    end

    def get_user_label(_user, id)
      error = Google::Apis::ClientError.new("Not Found") if @failing.include?(id)
      yield @labels.find { |label| label.id == id }, error
    end
  end

  setup do
    user = User.create!(email: "lea@example.com", password: "Password-123!")
    @account = user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
  end

  test "lists only the labels created by the user, sorted by name, with their thread count" do
    service = FakeService.new([label("INBOX", "INBOX", "system", 120), label("Label_2", "banque", "user", 3),
                               label("Label_1", "Appartement", "user", 12)])

    labels = GmailLabelLister.new(@account, service:).call

    assert_equal [%w[Label_1 Appartement], %w[Label_2 banque]], labels.map { |label| [label.id, label.name] }
    assert_equal [12, 3], labels.map(&:threads_total)
  end

  test "skips a label Gmail could not read" do
    service = FakeService.new([label("Label_1", "Appartement", "user", 12), label("Label_2", "Banque", "user", 3)],
                              failing: ["Label_2"])

    assert_equal ["Appartement"], GmailLabelLister.new(@account, service:).call.map(&:name)
  end

  test "marks the mailbox in error when Google refuses its token" do
    assert_raises(GmailConnection::Unavailable) do
      GmailLabelLister.new(@account, service: FakeService.new([], unauthorized: true)).call
    end
    assert_equal "error", @account.reload.status
  end

  private

  def label(id, name, type, threads_total)
    FakeService::Label.new(id:, name:, type:, threads_total:)
  end
end
