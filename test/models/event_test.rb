require "test_helper"

class EventTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Achat appartement")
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

  test "requires a title" do
    assert @project.events.new(kind: "task", title: "").invalid?
  end

  test "only takes a contact of the same project" do
    other = Project.create!(title: "Succession")
    stranger = other.contacts.create!(name: "Paul", address: "paul@example.com")
    event = @project.events.new(kind: "task", title: "Appeler Paul", contact: stranger)

    assert_not event.valid?
    assert event.errors.of_kind?(:contact, :invalid)
  end

  test "watches the due date of a task: its end date, or else its start date" do
    today = Date.new(2026, 12, 7)
    task = @project.events.new(kind: "task", title: "Envoyer le RIB", starts_on: today - 3, ends_on: today + 2)
    undated_end = @project.events.new(kind: "task", title: "Appeler la banque", starts_on: today - 1)

    assert_equal today + 2, task.deadline
    assert_equal today - 1, undated_end.deadline
    assert_nil @project.events.new(kind: "task", title: "Relire le compromis").deadline
    assert_nil @project.events.new(kind: "event", title: "Signature", starts_on: today).deadline
  end

  test "is late when it is open and its deadline has passed" do
    today = Date.new(2026, 12, 7)
    late = @project.events.new(kind: "task", title: "Envoyer le RIB", ends_on: today - 1)

    assert late.late?(today)
    assert_not @project.events.new(kind: "task", title: "Envoyer le RIB", ends_on: today).late?(today)
    assert_not @project.events.new(kind: "task", title: "Envoyer le RIB", ends_on: today - 1, status: "done").late?(today)
    assert_not @project.events.new(kind: "event", title: "Signature", starts_on: today - 1).late?(today)
    assert_not @project.events.new(kind: "task", title: "Relire le compromis").late?(today)
  end

  test "keeps no empty phase, and squishes it (#197)" do
    assert_nil @project.events.create!(kind: "task", title: "RIB", phase: "  ").phase
    assert_equal "Financement", @project.events.create!(kind: "task", title: "Prêt", phase: " Financement ").phase
  end
end
