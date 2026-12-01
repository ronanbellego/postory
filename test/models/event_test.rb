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
    assert @project.events.new(kind: "event").valid?
    assert @project.events.new(kind: "task").valid?

    %w[milestone todo waiting meeting].each do |kind|
      event = @project.events.new(kind: kind)

      assert_not event.valid?, "#{kind} should be rejected"
      assert_includes event.errors[:kind], "is not included in the list"
    end
  end

  test "accepts only open or done as status" do
    assert_not @project.events.new(kind: "task", status: "late").valid?
    assert @project.events.new(kind: "task", status: "done").valid?
    assert @project.events.new(kind: "event", status: nil).valid?
  end
end
