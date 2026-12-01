require "test_helper"

class TaskBoardTest < ActiveSupport::TestCase
  TODAY = Date.new(2026, 12, 1)

  setup do
    @project = Project.create!(title: "Achat appartement")
    @notaire = @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example")
  end

  test "sorts actions by due date, late ones first and undated ones last" do
    add_task("Souscrire l'assurance", ends_on: "2027-01-10")
    add_task("Choisir le déménageur")
    add_task("Envoyer le RIB", ends_on: "2026-11-27")
    add_task("Envoyer les bulletins", ends_on: "2026-12-05")

    assert_equal ["Envoyer le RIB", "Envoyer les bulletins", "Souscrire l'assurance", "Choisir le déménageur"],
                 board.actions.map(&:label)
  end

  test "sorts waitings by request date, the oldest first" do
    add_task("Attente : Offre de prêt", starts_on: "2026-11-24", contact: @notaire)
    add_task("Attente : Projet d'acte", starts_on: "2026-11-16")
    add_task("Attente : Attestation")

    assert_equal ["Projet d'acte", "Offre de prêt", "Attestation"], board.waitings.map(&:label)
  end

  test "tells actions and waitings apart by the « Attente : » prefix" do
    add_task("Attente : Offre de prêt")
    add_task("attente: Projet d'acte")
    add_task("Envoyer le RIB")
    add_task("Relancer l'attente de la banque")

    assert_equal ["Envoyer le RIB", "Relancer l'attente de la banque"], board.actions.map(&:label)
    assert_equal ["Offre de prêt", "Projet d'acte"], board.waitings.map(&:label)
  end

  test "leaves out done tasks and events" do
    add_task("Signer le compromis", status: "done")
    add_task("Attente : Offre reçue", status: "done")
    add_task("Sans statut", status: nil)
    @project.events.create!(kind: "event", title: "Signature", starts_on: "2026-12-10")

    assert_equal ["Sans statut"], board.actions.map(&:label)
    assert_empty board.waitings
  end

  test "counts the days late and the days waiting" do
    late = add_task("Envoyer le RIB", ends_on: "2026-11-27")
    upcoming = add_task("Envoyer les bulletins", ends_on: "2026-12-05")
    waiting = add_task("Attente : Projet d'acte", starts_on: "2026-11-16")

    assert_equal 4, board.days_late(late)
    assert_equal 0, board.days_late(upcoming)
    assert_equal 15, board.days_waiting(waiting)
  end

  private

  def board
    TaskBoard.new(@project.reload, today: TODAY)
  end

  def add_task(title, starts_on: nil, ends_on: nil, status: "open", contact: nil)
    @project.events.create!(kind: "task", title: title, starts_on: starts_on, ends_on: ends_on, status: status,
                            contact: contact)
  end
end
