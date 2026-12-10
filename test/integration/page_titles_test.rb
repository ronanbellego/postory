require "test_helper"

# Titres explicites, de plus de 20 caractères, sur chaque page (#217, checklist Le Wagon)
class PageTitlesTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Vente")
    @project.memberships.create!(user: @user, role: "owner")
  end

  test "gives every public page an explicit title of more than 20 characters" do
    token = SecureRandom.urlsafe_base64(32)
    @project.invitations.create!(email: "paul@example.com", invited_by: @user, expires_at: 7.days.from_now,
                                 token_digest: Digest::SHA256.hexdigest(token))

    {
      new_user_session_path => "Se connecter · Emailia.me",
      new_user_registration_path => "Créer un compte · Emailia.me",
      new_user_password_path => "Mot de passe oublié · Emailia.me",
      new_user_confirmation_path => "Renvoyer le mail de confirmation · Emailia.me",
      new_user_unlock_path => "Débloquer son compte · Emailia.me",
      invitation_path(token) => "Créer mon compte · Invitation · Emailia.me" # invité sans compte
    }.each do |path, title|
      get path
      assert_response :success
      assert_select "title", title
      assert_operator title.length, :>, 20, path
    end
  end

  test "names the view and the project, even when the project title is short" do
    sign_in @user

    {
      projects_path => "Accueil · Mes projets · Emailia.me",
      project_events_path(@project) => "Timeline · Vente · Emailia.me",
      project_documents_path(@project) => "Bibliothèque · Vente · Emailia.me",
      project_contacts_path(@project) => "Annuaire · Vente · Emailia.me",
      project_raw_emails_path(@project) => "Données brutes · Vente · Emailia.me",
      edit_user_registration_path => "Mon compte · Emailia.me"
    }.each do |path, title|
      get path
      assert_response :success
      assert_select "title", title
      assert_select "meta[property='og:title'][content=?]", title
    end
  end
end
