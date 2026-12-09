require "test_helper"

class GmailLabelImporterTest < ActiveSupport::TestCase
  include GmailTestHelper

  setup do
    @lea = User.create!(email: "lea@gmail.com", password: "Password-123!")
    @box = @lea.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    @flat = create_project("Achat appartement", @lea)
    @label = @flat.project_labels.create!(mail_account: @box, gmail_label_id: "Label_1", name: "Appartement")
  end

  test "imports whole threads, even the mails of a thread without the label, with their attachments" do
    service = FakeGmailService.new(
      "t1" => [msg("m1", %w[INBOX Label_1], "1@n.fr", attachments: { "Compromis.pdf" => "pdf" }),
               msg("m2", ["SENT"], "2@n.fr", from: "lea@gmail.com", to: "claire@notaire.fr")],
      "t2" => [msg("m3", ["INBOX"], "3@n.fr")]
    )

    assert_equal 2, import(@label, service).call

    assert_equal ["<1@n.fr>", "<2@n.fr>"], @flat.emails.order(:message_id).pluck(:message_id)
    assert_equal ["label"], @flat.project_emails.distinct.pluck(:source)
    assert_equal ["Compromis.pdf"], @flat.documents.pluck(:name)
    assert_equal [%w[m1 t1 INBOX,Label_1], %w[m2 t1 SENT]],
                 @box.mailbox_messages.order(:gmail_message_id)
                     .pluck(:gmail_message_id, :gmail_thread_id, :label_ids).map { |m, t, l| [m, t, l.join(",")] }
    assert_not Email.exists?(message_id: "<3@n.fr>")
  end

  test "reads every page of threads" do
    threads = (1..3).to_h { |i| ["t#{i}", [msg("m#{i}", ["Label_1"], "#{i}@n.fr")]] }

    import(@label, FakeGmailService.new(threads, page_size: 2)).call

    assert_equal 3, @flat.emails.count
  end

  test "attaches a thread to every project using the label, or one of its other labels, storing it once" do
    loan = create_project("Prêt immobilier", @lea)
    loan.project_labels.create!(mail_account: @box, gmail_label_id: "Label_2", name: "Banque")
    shared = create_project("Déménagement", @lea)
    shared.project_labels.create!(mail_account: @box, gmail_label_id: "Label_1", name: "Appartement")
    service = FakeGmailService.new("t1" => [msg("m1", %w[Label_1 Label_2], "1@n.fr")])

    import(@label, service).call

    assert_equal 1, Email.count
    assert_equal [1, 1, 1], [@flat, loan, shared].map { |project| project.emails.count }
  end

  test "imports nothing twice when run again, and does not read again a known mail" do
    service = FakeGmailService.new("t1" => [msg("m1", ["Label_1"], "1@n.fr", attachments: { "Plan.pdf" => "p" })])
    import(@label, service).call

    assert_equal 0, import(@label, service).call

    assert_equal 1, service.message_reads
    assert_equal [1, 1, 1], [Email.count, @flat.project_emails.count, @flat.documents.count]
  end

  test "does not bring back a mail the user erased, and still imports the rest of its thread (#165)" do
    service = FakeGmailService.new("t1" => [msg("m1", ["Label_1"], "1@n.fr"), msg("m2", ["Label_1"], "2@n.fr")])
    import(@label, service).call
    EmailEraser.new(@flat, [Email.find_by!(message_id: "<1@n.fr>")]).call

    import(@label, service).call

    assert_equal ["<2@n.fr>"], @flat.emails.pluck(:message_id)
    assert_not Email.exists?(message_id: "<1@n.fr>")
  end

  test "keeps one mail and the Gmail ids of each mailbox when two members receive it" do
    marc = User.create!(email: "marc@gmail.com", password: "Password-123!")
    @flat.memberships.create!(user: marc, role: "owner")
    marc_box = marc.mail_accounts.create!(provider: "gmail", address: "marc@gmail.com", status: "active")
    marc_label = @flat.project_labels.create!(mail_account: marc_box, gmail_label_id: "Label_9", name: "Appart")
    raw = raw_mail(message_id: "1@n.fr")

    import(@label, FakeGmailService.new("t1" => [{ id: "a1", label_ids: ["Label_1"], raw: }])).call
    import(marc_label, FakeGmailService.new("x7" => [{ id: "b5", label_ids: ["Label_9"], raw: }])).call

    email = Email.sole
    assert_equal [%w[a1 t1 Label_1], %w[b5 x7 Label_9]],
                 email.mailbox_messages.order(:gmail_message_id)
                      .pluck(:gmail_message_id, :gmail_thread_id, :label_ids).map { |m, t, l| [m, t, l.join] }
    assert_equal 1, @flat.project_emails.count
  end

  test "skips an unreadable mail and imports the others" do
    service = FakeGmailService.new("t1" => [msg("m1", ["Label_1"], "1@n.fr", from: nil), msg("m2", ["Label_1"], "2@n.fr")])

    assert_equal 1, import(@label, service).call

    assert_equal ["<2@n.fr>"], @flat.emails.pluck(:message_id)
  end

  test "skips a thread deleted in Gmail while the label is read, and imports the others" do
    service = FakeGmailService.new("t1" => [msg("m1", ["Label_1"], "1@n.fr")], "t2" => [msg("m2", ["Label_1"], "2@n.fr")])
    service.deleted_threads = ["t1"]

    assert_equal 1, import(@label, service).call

    assert_equal ["<2@n.fr>"], @flat.emails.pluck(:message_id)
  end

  test "imports nothing, without failing, for a label deleted in Gmail" do
    service = FakeGmailService.new("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    service.deleted_labels = ["Label_1"]

    assert_equal 0, import(@label, service).call
  end

  test "never brings back a mail removed by hand" do
    service = FakeGmailService.new("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    import(@label, service).call
    @flat.project_emails.sole.update!(removed_at: Time.current)

    import(@label, service).call

    assert_empty @flat.emails
  end

  test "marks the mailbox in error when Google refuses its token" do
    assert_raises(GmailConnection::Unavailable) do
      import(@label, FakeGmailService.new({}, unauthorized: true)).call
    end
    assert_equal "error", @box.reload.status
  end

  test "renews an access token that expires during a long import, and goes on" do
    @box.update!(refresh_token: "refresh-1")
    service = ExpiringService.new("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    token_client = Struct.new(:response) { def fetch_access_token! = response }
                         .new({ "access_token" => "access-2", "expires_in" => 3599 })
    connection = GmailConnection.new(@box, service:, token_client:)

    assert_equal 1, GmailLabelImporter.new(@label, connection:).call

    assert_equal ["active", "access-2"], [@box.reload.status, @box.access_token]
  end

  test "stops on a Google outage without touching the mailbox, so that the job can try again" do
    service = FakeGmailService.new("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    service.define_singleton_method(:get_user_thread) { |*, **| raise Google::Apis::ServerError, "Backend Error" }

    assert_raises(GmailConnection::Temporary) { import(@label, service).call }
    assert_equal "active", @box.reload.status
  end

  test "goes on when another import of the mailbox recorded the same mail at the same time" do
    service = RacingService.new("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    service.account = @box

    assert_equal 1, import(@label, service).call

    assert_equal 1, MailboxMessage.count
    assert_equal ["<1@n.fr>"], @flat.emails.pluck(:message_id)
  end

  test "uses the Gmail id when the mail has no Message-ID" do
    raw = raw_mail(message_id: nil).gsub(/^Message-ID:.*\r\n/i, "")

    import(@label, FakeGmailService.new("t1" => [{ id: "m1", label_ids: ["Label_1"], raw: }])).call

    assert_equal ["<gmail-m1@postory.invalid>"], @flat.emails.pluck(:message_id)
  end

  private

  # Refuse une fois le jeton d'accès, comme Google quand il expire au milieu d'un long import
  class ExpiringService < FakeGmailService
    def get_user_thread(*, **)
      return super if @refused

      @refused = true
      raise Google::Apis::AuthorizationError, "Unauthorized"
    end
  end

  # Un autre import de la même boîte enregistre le mail juste avant celui-ci
  class RacingService < FakeGmailService
    attr_accessor :account

    def get_user_message(user, id, format:)
      super.tap do |message|
        email = Email.create!(user: account.user, message_id: "<1@n.fr>", from_address: "claire@notaire.fr")
        email.mailbox_messages.create!(mail_account: account, gmail_message_id: id, gmail_thread_id: "t1")
      end
    end
  end

  def import(label, service)
    GmailLabelImporter.new(label, connection: GmailConnection.new(label.mail_account, service:))
  end

  def create_project(title, user)
    Project.create!(title:).tap { |project| project.memberships.create!(user:, role: "owner") }
  end

  def msg(id, label_ids, message_id, **)
    { id:, label_ids:, raw: raw_mail(message_id:, **) }
  end
end
