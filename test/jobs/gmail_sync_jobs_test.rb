require "test_helper"

class GmailSyncJobsTest < ActiveJob::TestCase
  setup do
    user = User.create!(email: "lea@example.com", password: "Password-123!")
    @withdrawn = mailbox(user, "retiree@gmail.com")
    @working = mailbox(user, "lea@gmail.com")
  end

  test "queues one synchronization per active Gmail mailbox, and none for the others" do
    in_error = mailbox(User.create!(email: "paul@example.com", password: "Password-123!"), "paul@gmail.com", "error")
    unlinked = mailbox(in_error.user, "paul.perso@gmail.com", "revoked")

    GmailSyncAllJob.perform_now

    synced = enqueued_jobs.select { |job| job["job_class"] == "GmailSyncJob" }
                          .map { |job| ActiveJob::Arguments.deserialize(job["arguments"]).first }
    assert_equal [@withdrawn, @working].sort_by(&:id), synced.sort_by(&:id)
    assert_not_includes synced, in_error
    assert_not_includes synced, unlinked
  end

  test "no longer synchronizes the mailboxes of an account being erased (revue de #208)" do
    @working.user.update_columns(erasing_at: Time.current)

    GmailSyncAllJob.perform_now
    assert_no_enqueued_jobs only: GmailSyncJob

    with_sync(@working => ->(_account) { flunk "une boîte d'un compte en cours de suppression ne se synchronise plus" }) do
      GmailSyncJob.perform_now(@working) # déjà en file quand la suppression a été demandée
    end
    assert_nil @working.reload.last_synced_at
  end

  test "puts a mailbox whose access was withdrawn in error without stopping the others" do
    with_sync(@withdrawn => ->(account) { GmailConnection.revoke!(account) }) do
      GmailSyncAllJob.perform_now
      perform_enqueued_jobs
    end

    assert_equal "error", @withdrawn.reload.status
    assert_nil @withdrawn.last_synced_at
    assert_equal "active", @working.reload.status
    assert_not_nil @working.last_synced_at
    assert_no_enqueued_jobs only: GmailSyncJob
  end

  test "tries again later, mailbox still active, when Google is temporarily unavailable" do
    with_sync(@working => ->(_account) { raise GmailConnection::Temporary, "Gmail ne répond pas" }) do
      assert_enqueued_with(job: GmailSyncJob, args: [@working]) { GmailSyncJob.perform_now(@working) }
    end

    assert_equal "active", @working.reload.status
  end

  test "lets an unexpected failure fail this mailbox only, still active" do
    with_sync(@withdrawn => ->(_account) { raise ArgumentError, "bogue de l'import" }) do
      assert_raises(ArgumentError) { GmailSyncJob.perform_now(@withdrawn) }
      GmailSyncJob.perform_now(@working)
    end

    assert_equal "active", @withdrawn.reload.status
    assert_not_nil @working.reload.last_synced_at
  end

  test "skips a mailbox that is no longer active when its turn comes" do
    @working.update!(status: "error")

    with_sync(@working => ->(_account) { flunk "une boîte en erreur ne doit pas être synchronisée" }) do
      GmailSyncJob.perform_now(@working)
    end
  end

  private

  def mailbox(user, address, status = "active")
    user.mail_accounts.create!(provider: "gmail", address:, status:, refresh_token: "refresh")
  end

  # Remplace la synchronisation le temps d'un bloc : pour les boîtes données, elle exécute le comportement donné ;
  # pour les autres, elle note seulement la date, comme une synchronisation réussie. Les tests n'appellent jamais Google.
  def with_sync(behaviors)
    GmailSync.singleton_class.define_method(:new) do |account, **|
      sync = Object.new
      behavior = behaviors.find { |mailbox, _| mailbox.id == account.id }&.last
      sync.define_singleton_method(:call) do
        behavior ? behavior.call(account) : account.update!(last_synced_at: Time.current)
      end
      sync
    end
    yield
  ensure
    GmailSync.singleton_class.remove_method(:new)
  end
end
