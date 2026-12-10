require "test_helper"

class GmailLabelImportJobTest < ActiveJob::TestCase
  include GmailTestHelper

  setup do
    user = User.create!(email: "lea@gmail.com", password: "Password-123!")
    @box = user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active",
                                      access_token: "a", token_expires_at: 1.hour.from_now)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user:, role: "owner")
    @label = @project.project_labels.create!(mail_account: @box, gmail_label_id: "Label_1", name: "Appartement")
  end

  test "imports the threads of the label" do
    with_gmail_service(FakeGmailService.new("t1" => [{ id: "m1", label_ids: ["Label_1"],
                                                       raw: raw_mail(message_id: "1@n.fr") }])) do
      GmailLabelImportJob.perform_now(@label)
    end

    assert_equal ["<1@n.fr>"], @project.emails.pluck(:message_id)
  end

  test "updates the open pages of the project once the mails are imported, not when none came (#258)" do
    thread = { "t1" => [{ id: "m1", label_ids: ["Label_1"], raw: raw_mail(message_id: "1@n.fr") }] }
    assert_turbo_stream_broadcasts([@project, :mails], count: 1) do
      with_gmail_service(FakeGmailService.new(thread)) { GmailLabelImportJob.perform_now(@label) }
    end

    again = capture_turbo_stream_broadcasts([@project, :mails]) do
      with_gmail_service(FakeGmailService.new(thread)) { GmailLabelImportJob.perform_now(@label) }
    end
    assert_empty again # rien de nouveau : la page n'a pas à bouger
  end

  test "tries again later when Google is momentarily unavailable" do
    service = FakeGmailService.new
    service.define_singleton_method(:list_user_threads) { |*, **| raise Google::Apis::RateLimitError, "Rate Limit" }

    with_gmail_service(service) { GmailLabelImportJob.perform_now(@label) }

    assert_enqueued_with(job: GmailLabelImportJob, args: [@label])
    assert_equal "active", @box.reload.status
  end

  test "gives up without trying again when the access was withdrawn" do
    with_gmail_service(FakeGmailService.new({}, unauthorized: true)) { GmailLabelImportJob.perform_now(@label) }

    assert_no_enqueued_jobs
    assert_equal "error", @box.reload.status
  end

  test "does nothing for a mailbox in error, nor for a label removed before the job ran" do
    @box.update!(status: "error")
    assert_nothing_raised { GmailLabelImportJob.perform_now(@label) }

    @label.destroy!
    assert_nothing_raised { perform_enqueued_jobs { GmailLabelImportJob.perform_later(@label) } }
  end

  test "shares its concurrency limit with the synchronization of the same mailbox" do
    import = GmailLabelImportJob.new(@label)
    sync = GmailSyncJob.new(@box)

    assert_equal sync.concurrency_key, import.concurrency_key
  end

  private

  # Les connexions à Gmail créées pendant le bloc utilisent le faux client donné
  def with_gmail_service(service)
    original = GmailConnection.method(:new)
    GmailConnection.singleton_class.define_method(:new) { |account, **| original.call(account, service:) }
    yield
  ensure
    GmailConnection.singleton_class.remove_method(:new)
  end
end
