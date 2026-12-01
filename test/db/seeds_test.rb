require "test_helper"

class SeedsTest < ActiveSupport::TestCase
  setup do
    capture_io { Rails.application.load_seed }
    @lea = User.find_by!(email: "lea@postory.example")
    @project = @lea.projects.sole
  end

  test "creates Léa's demo project, ready to sign in" do
    assert @lea.valid_password?("Postory-Demo-2026!")
    assert @lea.active_for_authentication?
    assert_equal "Achat de l'appartement rue des Lilas", @project.title
    assert_equal "owner", @lea.memberships.sole.role
  end

  test "fills every view of the project" do
    assert_equal 4, @project.contacts.count
    assert_equal 5, @project.emails.count
    assert @project.emails.all? { |email| email.raw.attached? }
    assert_equal 5, @project.documents.count
    assert_equal 1, @project.documents.where.not(original_id: nil).count
    assert_equal Event::KINDS.sort, @project.events.distinct.pluck(:kind).sort
  end

  test "can run twice without duplicates" do
    assert_no_difference -> { User.count + Project.count + Email.count + Document.count + Event.count } do
      capture_io { Rails.application.load_seed }
    end
  end

  test "converts events from a former version of the seed" do
    @project.events.find_by!(title: "Offre acceptée").update_column(:kind, "milestone")
    @project.events.find_by!(title: "Attente : Offre de prêt définitive")
            .update_columns(kind: "waiting", title: "Offre de prêt définitive")

    assert_no_difference -> { Event.count } do
      capture_io { Rails.application.load_seed }
    end
    assert_equal "event", @project.events.find_by!(title: "Offre acceptée").kind
    assert_equal "task", @project.events.find_by!(title: "Attente : Offre de prêt définitive").kind
    assert_not @project.events.exists?(title: "Offre de prêt définitive")
  end

  test "fills the À faire and En attente blocks, with a late action" do
    board = TaskBoard.new(@project, today: Date.new(2026, 12, 1))

    assert_equal "Envoyer le RIB au notaire", board.actions.first.label
    assert board.days_late(board.actions.first).positive?
    assert_equal ["Projet d'acte de vente", "Offre de prêt définitive"], board.waitings.map(&:label)
  end
end
