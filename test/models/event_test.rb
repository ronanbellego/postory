require "test_helper"

class EventTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Achat appartement")
  end

  test "does not require a contact or an email" do
    event = @project.events.create!(kind: "todo", title: "Envoyer le RIB", ends_on: Date.new(2026, 12, 10), status: "open")

    assert_nil event.contact
    assert_nil event.email
  end

  test "accepts only known kinds" do
    event = @project.events.new(kind: "meeting")

    assert_not event.valid?
    assert_includes event.errors[:kind], "is not included in the list"
  end

  test "accepts only open or done as status" do
    assert_not @project.events.new(kind: "todo", status: "late").valid?
    assert @project.events.new(kind: "milestone", status: nil).valid?
  end
end
