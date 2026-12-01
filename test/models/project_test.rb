require "test_helper"

class ProjectTest < ActiveSupport::TestCase
  test "generates a unique inbound token" do
    first = Project.create!(title: "Achat appartement")
    second = Project.create!(title: "Succession")

    assert first.inbound_token.present?
    assert_not_equal first.inbound_token, second.inbound_token
  end

  test "requires a title" do
    project = Project.new

    assert_not project.valid?
    assert_includes project.errors[:title], "can't be blank"
  end

  test "rejects a duplicate inbound token" do
    first = Project.create!(title: "Achat appartement")
    duplicate = Project.new(title: "Autre", inbound_token: first.inbound_token)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:inbound_token], "has already been taken"
  end

  test "destroys its dependent records" do
    project = Project.create!(title: "Achat appartement")
    project.contacts.create!(address: "notaire@etude.fr")
    project.events.create!(kind: "milestone", title: "Signature")

    assert_difference -> { Contact.count + Event.count }, -2 do
      project.destroy
    end
  end
end
