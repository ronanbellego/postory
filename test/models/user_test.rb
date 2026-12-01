require "test_helper"

class UserTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "password123")
  end

  test "requires confirmation before signing in" do
    assert_not @user.confirmed?
    assert_not @user.active_for_authentication?

    @user.confirm

    assert @user.active_for_authentication?
  end

  test "locks the account after too many failed attempts" do
    @user.confirm
    Devise.maximum_attempts.times { @user.valid_for_authentication? { false } }

    assert @user.reload.access_locked?
  end

  test "reaches its projects through memberships" do
    project = Project.create!(title: "Achat appartement", inbound_token: "token-1")
    Membership.create!(user: @user, project: project, role: "owner")

    assert_equal [project], @user.projects
    assert_equal [@user], project.users
  end
end
