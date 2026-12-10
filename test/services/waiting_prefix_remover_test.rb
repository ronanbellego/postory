require "test_helper"

class WaitingPrefixRemoverTest < ActiveSupport::TestCase
  setup do
    user = User.create!(email: "lea@example.com", password: "Password-123!")
    @project = Project.create!(title: "Achat")
    @project.memberships.create!(user: user, role: "owner")
  end

  test "retire le préfixe « Attente : » des tâches et garde leurs dates" do
    waiting = @project.events.create!(kind: "task", title: "Attente : Offre de prêt", starts_on: "2026-11-24",
                                      ends_on: "2026-12-10", status: "open")
    lowercase = @project.events.create!(kind: "task", title: "attente: Projet d'acte", status: "open")
    action = @project.events.create!(kind: "task", title: "Envoyer le RIB", status: "open")
    event = @project.events.create!(kind: "event", title: "Attente : un événement")

    assert_equal 2, WaitingPrefixRemover.new.call

    assert_equal "Offre de prêt", waiting.reload.title
    assert_equal Date.new(2026, 12, 10), waiting.due_on
    assert_equal "Projet d'acte", lowercase.reload.title
    assert_equal "Envoyer le RIB", action.reload.title
    assert_equal "Attente : un événement", event.reload.title, "seules les tâches étaient des attentes"
  end

  test "laisse une tâche dont le titre n'est que le préfixe" do
    task = @project.events.create!(kind: "task", title: "Attente :", status: "open")

    assert_equal 0, WaitingPrefixRemover.new.call
    assert_equal "Attente :", task.reload.title
  end
end
