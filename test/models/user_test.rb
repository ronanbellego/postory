require "test_helper"

class UserTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: VALID_PASSWORD)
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
    project = Project.create!(title: "Achat appartement")
    Membership.create!(user: @user, project: project, role: "owner")

    assert_equal [project], @user.projects
    assert_equal [@user], project.users
  end

  test "accepts a password that follows the policy" do
    assert User.new(email: "paul@example.com", password: VALID_PASSWORD).valid?
  end

  test "rejects a password that is too short or too simple" do
    too_short = User.new(email: "paul@example.com", password: "Court-1!")
    too_simple = User.new(email: "paul@example.com", password: "motdepasselong")

    assert_not too_short.valid?
    assert too_short.errors.of_kind?(:password, :too_short)
    assert_not too_simple.valid?
    assert too_simple.errors.of_kind?(:password, :invalid)
  end
end
