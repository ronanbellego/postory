require "test_helper"

class GmailSyncTest < ActiveSupport::TestCase
  include GmailTestHelper
  include ActiveJob::TestHelper

  setup do
    @lea = User.create!(email: "lea@gmail.com", password: "Password-123!")
    @account = @lea.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @lea, role: "owner")
    @label = @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_1", name: "Appartement")
  end

  test "imports every label of the projects on the first synchronization, then notes the date and resume point" do
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr")], "t2" => [msg("m2", ["INBOX"], "2@n.fr")])
    service.history_id = 2000

    freeze_time do
      sync(service)

      assert_equal ["<1@n.fr>"], @project.emails.pluck(:message_id)
      assert_equal [Time.current, "2000"], [@account.reload.last_synced_at, @account.sync_cursor]
    end
  end

  test "imports the threads where a labeled mail arrived since the resume point, and only those" do
    @account.update!(sync_cursor: "1500")
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr"), msg("m2", ["SENT"], "2@n.fr")],
                    "t2" => [msg("m3", ["INBOX"], "3@n.fr")])
    service.history = [{ added: "m1" }, { added: "m3" }]
    service.history_id = 1600

    sync(service)

    assert_equal ["<1@n.fr>", "<2@n.fr>"], @project.emails.order(:message_id).pluck(:message_id)
    assert_equal "1600", @account.reload.sync_cursor
  end

  test "updates the open pages of the project when new mails were attached, not otherwise (#258)" do
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    service.history_id = 2000
    assert_turbo_stream_broadcasts([@project, :mails], count: 1) { sync(service) }

    @account.update!(sync_cursor: "2000")
    service.history = []
    assert_empty(capture_turbo_stream_broadcasts([@project, :mails]) { sync(service) })
  end

  test "imports the whole thread of a mail that just received a label of a project" do
    @account.update!(sync_cursor: "1500")
    service = gmail("t5" => [msg("m5", %w[INBOX Label_1], "5@n.fr"), msg("m6", ["INBOX"], "6@n.fr")])
    service.history = [{ labeled: "m5", label_ids: ["Label_1"] }]

    sync(service)

    assert_equal 2, @project.emails.count
  end

  test "reads every labeled thread again when Gmail no longer knows the resume point" do
    @account.update!(sync_cursor: "12")
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    service.expired_cursor = "12"
    service.history_id = 3000

    sync(service)

    assert_equal 1, @project.emails.count
    assert_equal "3000", @account.reload.sync_cursor
  end

  test "imports nothing twice when the same changes come again" do
    @account.update!(sync_cursor: "1500")
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr", attachments: { "Plan.pdf" => "p" })])
    service.history = [{ added: "m1" }]

    2.times { sync(service) }

    assert_equal [1, 1, 1], [Email.count, @project.project_emails.count, @project.documents.count]
    assert_equal 1, service.message_reads
  end

  test "never removes a mail whose label was removed in Gmail" do
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    sync(service)
    unlabeled = gmail("t1" => [msg("m1", ["INBOX"], "1@n.fr")])
    unlabeled.history = [{ added: "m1" }]

    sync(unlabeled)

    assert_equal ["<1@n.fr>"], @project.emails.pluck(:message_id)
  end

  test "follows the name of a label renamed in Gmail" do
    service = gmail
    service.label_names = { "Label_1" => "Appartement rue des Lilas", "Label_7" => "Autre" }

    sync(service)

    assert_equal "Appartement rue des Lilas", @label.reload.name
  end

  test "only notes the date and resume point of a mailbox without any project label" do
    @label.destroy!

    sync(gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr")]))

    assert_equal "1000", @account.reload.sync_cursor
    assert_equal 0, Email.count
  end

  test "skips a thread deleted in Gmail since it entered the history, imports the others and moves on" do
    @account.update!(sync_cursor: "1500")
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr")], "t2" => [msg("m2", ["Label_1"], "2@n.fr")])
    service.history = [{ added: "m1" }, { added: "m2" }]
    service.deleted_threads = ["t1"]
    service.history_id = 1600

    sync(service)

    assert_equal ["<2@n.fr>"], @project.emails.pluck(:message_id)
    assert_equal "1600", @account.reload.sync_cursor
    assert_equal 0, service.label_reads, "un fil supprimé ne doit pas relancer la relecture des libellés"
  end

  test "imports a reply that arrived without label in a thread already imported" do
    sync(gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr")]))
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr"), msg("m2", ["INBOX"], "2@n.fr")])
    service.history = [{ added: "m2" }]

    sync(service)

    assert_equal ["<1@n.fr>", "<2@n.fr>"], @project.emails.order(:message_id).pluck(:message_id)
  end

  test "leaves aside a label deleted in Gmail when reading every label again" do
    other = @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_2", name: "Banque")
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    service.deleted_labels = ["Label_2"]
    service.history_id = 2000

    sync(service)

    assert_equal ["<1@n.fr>"], @project.emails.pluck(:message_id)
    assert_equal ["Banque", "2000"], [other.reload.name, @account.reload.sync_cursor]
  end

  test "keeps the resume point when the Gmail profile gives none" do
    @account.update!(sync_cursor: "1500")
    service = gmail
    service.define_singleton_method(:get_user_profile) { |_user| Struct.new(:history_id).new(nil) }

    sync(service)

    assert_equal "1500", @account.reload.sync_cursor
  end

  test "has the agent read the few conversations a synchronization brought, when automatic reading is enabled" do
    @account.update!(sync_cursor: "1500")
    service = gmail("t1" => [msg("m1", ["Label_1"], "1@n.fr")])
    service.history = [{ added: "m1" }]

    with_env("AI_AUTO_ANALYSIS_ENABLED" => "true") do
      assert_enqueued_jobs(1, only: AnalyzeEmailJob) { sync(service) }
      assert_no_enqueued_jobs(only: AnalyzeEmailJob) { sync(service) }
    end
    assert_equal ["automatic"], @project.email_analyses.pluck(:trigger_source)
  end

  test "leaves a large import to the initial reading, and reads nothing by itself unless enabled" do
    threads = (1..6).to_h { |i| ["t#{i}", [msg("m#{i}", ["Label_1"], "#{i}@n.fr")]] }

    with_env("AI_AUTO_ANALYSIS_ENABLED" => "true") do
      assert_no_enqueued_jobs(only: AnalyzeEmailJob) { sync(gmail(threads)) }
    end
    assert_equal 6, ProjectReading.new(@project).unread_count

    @account.update!(sync_cursor: nil)
    small = gmail("t7" => [msg("m7", ["Label_1"], "7@n.fr")])
    assert_no_enqueued_jobs(only: AnalyzeEmailJob) { sync(small) }
  end

  test "does not note a synchronization when the access was withdrawn" do
    assert_raises(GmailConnection::Unavailable) { sync(FakeGmailService.new({}, unauthorized: true)) }

    assert_equal "error", @account.reload.status
    assert_nil @account.last_synced_at
  end

  private

  def gmail(threads = {})
    FakeGmailService.new(threads)
  end

  def sync(service)
    GmailSync.new(@account, connection: GmailConnection.new(@account, service:)).call
  end

  def msg(id, label_ids, message_id, **)
    { id:, label_ids:, raw: raw_mail(message_id:, **) }
  end
end
