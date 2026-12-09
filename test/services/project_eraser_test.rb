require "test_helper"

class ProjectEraserTest < ActiveSupport::TestCase
  include ReadingTestHelper

  test "erases the project, its mails, its pieces and its tasks, but not a mail another project keeps" do
    project = reading_project
    user = project.memberships.first.user
    mine = thread_mail(project, "<1@n.fr>", sent_at: 2.days.ago)
    shared = thread_mail(project, "<2@n.fr>", sent_at: 1.day.ago)
    other = Project.create!(title: "Succession")
    other.memberships.create!(user:, role: "owner")
    other.project_emails.create!(email: shared, source: "label")
    note = project.documents.create!(name: "Ma note", note: "Penser au RIB")
    project.events.create!(kind: "task", title: "Signer", status: "open")

    ProjectEraser.new(project).call

    assert_not Project.exists?(project.id)
    assert_not Email.exists?(mine.id)
    assert_not Document.exists?(note.id)
    assert_equal [shared], other.emails.to_a
  end
end
