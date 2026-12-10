require "test_helper"

# Pages de compte en français (#151) : vues de Devise branchées sur devise-i18n, vocabulaire du projet
class AccountPagesTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
  end

  test "shows the sign in page in French" do
    get new_user_session_path

    assert_response :success
    assert_select "html[lang='fr']"
    assert_select "h2", "Se connecter"
    assert_select "label", "Adresse mail"
    assert_select "label", "Mot de passe"
    assert_select "input[type='submit'][value='Se connecter']"
    assert_select "a[href=?]", new_user_registration_path, "Créer un compte"
    assert_select "a[href=?]", new_user_password_path, /Mot de passe oublié/
    assert_no_match(/Log in|Sign up|Forgot your password|Didn't receive/, response.body)
  end

  test "shows the sign up, password and confirmation pages in French" do
    get new_user_registration_path
    assert_select "h2", "Créer un compte"
    assert_select "input[type='submit'][value='Créer un compte']"

    get new_user_password_path
    assert_select "h2", "Mot de passe oublié ?"
    assert_select "input[type='submit'][value='Recevoir un lien pour changer de mot de passe']"

    get new_user_confirmation_path
    assert_select "h2", "Recevoir à nouveau le mail de confirmation"
  end

  test "rejects wrong credentials with a French message" do
    post user_session_path, params: { user: { email: "lea@example.com", password: "mauvais" } }

    assert_response :unprocessable_content
    assert_match "Adresse mail ou mot de passe incorrect.", response.body
  end

  test "shows the account page in French" do
    sign_in @user

    get edit_user_registration_path

    assert_select "h2", "Mon compte"
    assert_select "form[action=?] input[type=password][name='user[current_password]']", user_registration_path
    assert_select "button.auth-danger", "Supprimer mon compte"
    assert_select "input[type='submit'][value='Enregistrer']"
  end

  test "sends the reset password mail in French" do
    assert_emails 1 do
      post user_password_path, params: { user: { email: "lea@example.com" } }
    end

    mail = ActionMailer::Base.deliveries.last
    assert_equal "Instructions pour changer le mot de passe", mail.subject
    assert_match "Changer mon mot de passe", mail.body.encoded
    assert_match "ignorez ce mail", mail.body.encoded
  end

  test "deletes the account in the background once the password is confirmed (#165)" do
    sign_in @user

    delete user_registration_path, params: { user: { current_password: "mauvais" } }
    assert_redirected_to edit_user_registration_path
    assert_equal "Mot de passe incorrect : le compte n'a pas été supprimé.", flash[:alert]

    assert_enqueued_with(job: EraseAccountJob, args: [@user]) do
      delete user_registration_path, params: { user: { current_password: "Password-123!" } }
    end
    assert_redirected_to new_user_session_path
    assert @user.reload.erasing_at
    assert_not @user.access_locked? # pas de verrou Devise, qui se lève au bout de 15 minutes

    get root_path
    assert_redirected_to new_user_session_path
  end

  test "refuses to sign in to an account being erased, even after the lock delay (revue de #208)" do
    @user.update_columns(erasing_at: 1.hour.ago)

    post user_session_path, params: { user: { email: "lea@example.com", password: "Password-123!" } }

    assert_redirected_to new_user_session_path
    assert_equal "Ce compte est en cours de suppression.", flash[:alert]
    get root_path
    assert_redirected_to new_user_session_path
  end

  test "signs out a session opened elsewhere at its next request once the erasure is asked (revue de #208)" do
    sign_in @user
    get root_path
    assert_response :success

    @user.update_columns(erasing_at: Time.current) # demandée depuis un autre appareil

    get root_path
    assert_redirected_to new_user_session_path
  end
end
