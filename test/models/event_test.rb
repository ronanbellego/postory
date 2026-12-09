require "test_helper"

class EventTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Achat appartement")
  end

  test "finds an element of the same kind whose title is the same or contains the other (#172)" do
    signature = Event.new(kind: "event", title: "Signature du compromis")
    bulletins = Event.new(kind: "task", title: "Envoi des trois derniers bulletins de salaire à la banque")
    rendez_vous = Event.new(kind: "event", title: "Rendez-vous")
    events = [signature, bulletins, rendez_vous]

    assert_equal signature, Event.similar(events, kind: "event", title: "Signature du compromis de vente")
    assert_equal bulletins, Event.similar(events, kind: "task", title: "Envoi des trois derniers bulletins de salaire")
    assert_equal signature, Event.similar(events, kind: "event", title: "SIGNATURE DU COMPROMIS !")
    assert_nil Event.similar(events, kind: "task", title: "Signature du compromis") # pas le même type
    assert_nil Event.similar(events, kind: "event", title: "Rendez-vous chez le notaire") # moins de trois mots
    assert_nil Event.similar(events, kind: "event", title: "")
  end

  test "does not require a contact or an email" do
    event = @project.events.create!(kind: "task", title: "Envoyer le RIB", ends_on: Date.new(2026, 12, 10), status: "open")

    assert_nil event.contact
    assert_nil event.email
  end

  test "is either an event or a task" do
    assert @project.events.new(kind: "event", title: "Signature").valid?
    assert @project.events.new(kind: "task", title: "Envoyer le RIB").valid?

    %w[milestone todo waiting meeting].each do |kind|
      event = @project.events.new(kind: kind, title: "Signature")

      assert_not event.valid?, "#{kind} should be rejected"
      assert event.errors.of_kind?(:kind, :inclusion)
    end
  end

  test "accepts only open or done as status" do
    assert_not @project.events.new(kind: "task", title: "Envoyer le RIB", status: "late").valid?
    assert @project.events.new(kind: "task", title: "Envoyer le RIB", status: "done").valid?
    assert @project.events.new(kind: "event", title: "Signature", status: nil).valid?
  end

  test "requires a title, the « Attente : » prefix aside" do
    assert @project.events.new(kind: "task", title: "").invalid?
    assert @project.events.new(kind: "task", title: "Attente : ").invalid?
  end

  test "adds or removes the « Attente : » prefix from the form choice" do
    waiting = @project.events.create!(kind: "task", title: "Offre de prêt", waiting: "1")
    assert_equal "Attente : Offre de prêt", waiting.title

    waiting.update!(waiting: "0")
    assert_equal "Offre de prêt", waiting.title

    kept = @project.events.create!(kind: "task", title: "Attente : Projet d'acte")
    assert kept.waiting?, "no choice in the form keeps the title as typed"
  end

  test "only takes a contact of the same project" do
    other = Project.create!(title: "Succession")
    stranger = other.contacts.create!(name: "Paul", address: "paul@example.com")
    event = @project.events.new(kind: "task", title: "Appeler Paul", contact: stranger)

    assert_not event.valid?
    assert event.errors.of_kind?(:contact, :invalid)
  end

  test "is a waiting when its title starts with « Attente : »" do
    waiting = @project.events.new(kind: "task", title: "Attente : Offre de prêt définitive")

    assert waiting.waiting?
    assert_not waiting.action?
    assert_equal "Offre de prêt définitive", waiting.label
  end

  test "is an action otherwise, and an event is neither" do
    action = @project.events.new(kind: "task", title: "Envoyer le RIB")
    event = @project.events.new(kind: "event", title: "Attente : signature")

    assert action.action?
    assert_not action.waiting?
    assert_not event.action?
    assert_not event.waiting?
    assert_equal "Envoyer le RIB", action.label
  end

  test "watches the due date of an action and the expected answer of a waiting" do
    today = Date.new(2026, 12, 7)
    action = @project.events.new(kind: "task", title: "Envoyer le RIB", starts_on: today - 3, ends_on: today + 2)
    undated_end = @project.events.new(kind: "task", title: "Appeler la banque", starts_on: today - 1)
    waiting = @project.events.new(kind: "task", title: "Attente : Offre de prêt", starts_on: today - 10)

    assert_equal today + 2, action.deadline
    assert_equal today - 1, undated_end.deadline
    assert_nil waiting.deadline # pas de date de réponse attendue : la date de la demande ne compte pas
    assert_nil @project.events.new(kind: "event", title: "Signature", starts_on: today).deadline

    waiting.ends_on = today - 1
    assert_equal today - 1, waiting.deadline
  end

  test "is late when it is open and its deadline has passed" do
    today = Date.new(2026, 12, 7)
    late = @project.events.new(kind: "task", title: "Envoyer le RIB", ends_on: today - 1)

    assert late.late?(today)
    assert_not @project.events.new(kind: "task", title: "Envoyer le RIB", ends_on: today).late?(today)
    assert_not @project.events.new(kind: "task", title: "Envoyer le RIB", ends_on: today - 1, status: "done").late?(today)
    assert_not @project.events.new(kind: "event", title: "Signature", starts_on: today - 1).late?(today)
    assert_not @project.events.new(kind: "task", title: "Attente : Offre", starts_on: today - 9).late?(today)
  end
end
