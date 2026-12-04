require "test_helper"

class GmailLabelImportJobTest < ActiveJob::TestCase
  include GmailTestHelper

  setup do
    user = User.create!(email: "lea@gmail.com", password: "Password-123!")
    box = user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active",
                                     access_token: "a", token_expires_at: 1.hour.from_now)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user:, role: "owner")
    @label = @project.project_labels.create!(mail_account: box, gmail_label_id: "Label_1", name: "Appartement")
  end

  test "imports the threads of the label" do
    service = FakeGmailService.new("t1" => [{ id: "m1", label_ids: ["Label_1"], raw: raw_mail(message_id: "1@n.fr") }])
    GmailConnection.singleton_class.define_method(:new) { |*| Struct.new(:call).new(service) }

    GmailLabelImportJob.perform_now(@label)

    assert_equal ["<1@n.fr>"], @project.emails.pluck(:message_id)
  ensure
    GmailConnection.singleton_class.remove_method(:new)
  end

  test "gives up quietly when the label was removed before the job ran" do
    @label.destroy!

    assert_nothing_raised { perform_enqueued_jobs { GmailLabelImportJob.perform_later(@label) } }
  end
end
