require "test_helper"

class UserTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!")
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

  test "requires an uppercase letter, a digit and a special character in the password" do
    { "password-123!" => "sans majuscule", "Password-abc!" => "sans chiffre", "Password1234" => "sans caractère spécial" }
      .each do |password, missing|
        user = User.new(email: "paul@example.com", password:)

        assert_not user.valid?, "mot de passe accepté #{missing}"
        assert_includes user.errors[:password], "doit contenir au moins une majuscule, un chiffre et un caractère spécial"
      end
  end

  test "accepts a complex password, accented capitals and other symbols included" do
    %w[Password-123! Écrire+2026€ Mot_de_passe9].each do |password|
      assert User.new(email: "paul@example.com", password:).valid?, "#{password} refusé"
    end
  end

  test "does not check the complexity when the password is left unchanged" do
    user = User.find(@user.id)
    user.email = "lea.martin@example.com"

    assert user.valid?
  end
end
