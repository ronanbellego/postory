require "test_helper"

class ProjectOverviewTest < ActiveSupport::TestCase
  include ReadingTestHelper
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!")
    @project = Project.create!(title: "Achat appartement")
    @empty = Project.create!(title: "Succession")
  end

  test "counts the attached mails, open tasks, pieces and suggestions to examine of each project" do
    kept = attach("<kept@n.fr>", 1.day.ago)
    removed = attach("<removed@n.fr>", 2.hours.ago, removed: true)
    @project.events.create!(kind: "task", status: "open", title: "Envoyer le RIB")
    @project.events.create!(kind: "task", status: "done", title: "Signer")
    @project.events.create!(kind: "event", title: "Signature", starts_on: Date.current)
    piece = @project.documents.create!(name: "Compromis.pdf")
    @project.documents.create!(name: "Compromis v2.pdf", original: piece)
    suggestion_for(@project, kept, title: "Relancer")
    suggestion_for(@project, kept, title: "Payer", status: "rejected")
    suggestion_for(@project, removed, title: "Sous un mail retiré")

    overviews = ProjectOverview.for([@project, @empty])

    overview = overviews[@project.id]
    assert_equal [1, 1, 1, 1], [overview.mails, overview.open_tasks, overview.pieces, overview.suggestions]
    assert_equal ProjectOverview.new(mails: 0, open_tasks: 0, pieces: 0, suggestions: 0),
                 overviews[@empty.id]
  end


  test "counts the attachments and contacts to validate with the suggestions (#172)" do
    kept = attach("<kept@n.fr>", 1.day.ago)
    removed = attach("<removed@n.fr>", 2.hours.ago, removed: true)
    @project.documents.create!(name: "Offre.pdf", email: kept, status: "pending")
    @project.documents.create!(name: "Retiré.pdf", email: removed, status: "pending")
    @project.contacts.create!(address: "julien@agence.fr", status: "pending")

    assert_equal 2, ProjectOverview.for([@project])[@project.id].suggestions
  end

  private

  def attach(message_id, sent_at, removed: false)
    email = @user.emails.create!(message_id:, from_address: "a@b.fr", subject: "Mail", sent_at:)
    ProjectEmail.create!(project: @project, email:, removed_at: (Time.current if removed))
    @project.contacts.pending.update_all(status: "accepted") # contacts déjà validés (#172)
    email
  end
end
