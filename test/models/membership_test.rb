require "test_helper"

class MembershipTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "password123")
    @project = Project.create!(title: "Achat appartement")
  end

  test "accepts the owner role" do
    assert Membership.new(user: @user, project: @project, role: "owner").valid?
  end

  test "rejects an unknown role" do
    membership = Membership.new(user: @user, project: @project, role: "admin")

    assert_not membership.valid?
    assert_includes membership.errors[:role], "is not included in the list"
  end

  test "links a user to a project only once" do
    Membership.create!(user: @user, project: @project, role: "owner")

    assert_not Membership.new(user: @user, project: @project, role: "owner").valid?
  end
end
