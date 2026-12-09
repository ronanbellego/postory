require "test_helper"

class MailAccountsControllerTest < ActionDispatch::IntegrationTest
  READONLY = "https://www.googleapis.com/auth/gmail.readonly".freeze

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    OmniAuth.config.test_mode = true
  end

  teardown do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  test "asks to sign in first" do
    get new_mail_account_path

    assert_redirected_to new_user_session_path
  end

  test "offers to connect Gmail on the home page, and explains what the application will read" do
    sign_in @user
    get root_path

    assert_select ".home-projects a.ps-pill[href=?][data-turbo-frame='modal']", new_mail_account_path, text: /Connecter Gmail/

    get new_mail_account_path
    assert_response :success
    assert_select "dialog h2", "Connecter Gmail"
    assert_select ".gmail-terms", /les seuls mails qui portent les libellés choisis/
    assert_select ".gmail-terms", /envoyer un mail en votre nom/
    assert_select ".gmail-terms-note", /Emailia.me ne lira que les libellés que vous choisirez/
    assert_select "form[action='/auth/google_oauth2'][method='post'][data-turbo='false'] button", "Continuer avec Google"
  end

  test "links the mailbox when Google comes back, then shows it on the home page" do
    OmniAuth.config.mock_auth[:google_oauth2] = auth(scope: "email openid #{READONLY}")
    sign_in @user

    post "/auth/google_oauth2"
    follow_redirect!

    assert_redirected_to root_path
    assert_equal "Votre boîte Gmail lea@gmail.com est reliée.", flash[:notice]
    account = @user.mail_accounts.sole
    assert_equal ["gmail", "active", "refresh-1"], [account.provider, account.status, account.refresh_token]

    follow_redirect!
    assert_select "a.home-gmail", /Gmail relié · lea@gmail.com/
    assert_select ".home-projects a[href=?]", new_mail_account_path, 0
  end

  test "sends back to the explanation when the right to read mails was not granted" do
    OmniAuth.config.mock_auth[:google_oauth2] = auth(scope: "email openid")
    sign_in @user

    post "/auth/google_oauth2"
    follow_redirect!

    assert_redirected_to new_mail_account_path
    assert_match(/n'a pas reçu le droit de lire vos mails/, flash[:alert])
    assert_empty @user.mail_accounts
  end

  test "comes back to the explanation when the user cancels on the Google screen" do
    OmniAuth.config.mock_auth[:google_oauth2] = :access_denied
    sign_in @user

    post "/auth/google_oauth2"
    follow_redirect! # retour de Google, en échec
    follow_redirect! # vers auth/failure

    assert_response :success
    assert_select ".gmail-failure", "Vous avez refusé l'accès à Gmail : aucune boîte n'a été reliée."
    assert_empty @user.mail_accounts
  end

  test "explains a refusal on the Google screen" do
    sign_in @user

    get gmail_failure_path, params: { message: "access_denied", strategy: "google_oauth2" }

    assert_response :success
    assert_select ".gmail-failure[role='alert']", "Vous avez refusé l'accès à Gmail : aucune boîte n'a été reliée."
  end

  test "shows a generic message for any other failure, without repeating it" do
    sign_in @user

    get gmail_failure_path, params: { message: "<script>alert(1)</script>" }

    assert_select ".gmail-failure", "La connexion à Gmail n'a pas abouti. Réessayez dans un instant."
    assert_no_match "<script>alert(1)</script>", response.body
  end

  test "shows each linked mailbox with its last synchronization and a button to synchronize now" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active",
                                last_synced_at: 5.minutes.ago)
    sign_in @user

    get mail_accounts_path

    assert_response :success
    assert_select "dialog h2", "Boîte Gmail"
    assert_select ".mailbox-address", /lea@gmail.com/
    assert_select ".mailbox-meta", /Dernière synchronisation il y a 5 min/
    assert_select "form[action=?] button", mail_account_sync_path(@user.mail_accounts.sole), "Synchroniser maintenant"
    assert_select "form[action=?][data-turbo-confirm] input[name=_method][value=delete]",
                  mail_account_link_path(@user.mail_accounts.sole)
    assert_select "form[action=?] button.mailbox-unlink", mail_account_link_path(@user.mail_accounts.sole),
                  "Délier cette boîte"
  end

  test "warns clearly about a mailbox Google no longer gives access to, with a button to link it again" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "error")
    sign_in @user

    get mail_accounts_path

    assert_select ".mailbox .gmail-failure[role=alert]", /Google ne donne plus accès à cette boîte/
    assert_select ".mailbox a[href=?]", new_mail_account_path, "Relier de nouveau"
    assert_select ".mailbox form", 0

    get root_path
    assert_select "a.home-gmail[href=?]", mail_accounts_path, /Gmail à relier de nouveau · lea@gmail.com/
  end

  test "shows a mailbox unlinked by the user, with a button to link it again, and offers Gmail again at home (#164)" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "revoked")
    sign_in @user

    get mail_accounts_path

    assert_select ".mailbox .mailbox-meta", /Boîte déliée : Emailia.me n'y a plus accès/
    assert_select ".mailbox .gmail-failure", 0
    assert_select ".mailbox a[href=?]", new_mail_account_path, "Relier de nouveau"
    assert_select ".mailbox form", 0

    get root_path
    assert_select ".home-projects a.ps-pill[href=?]", new_mail_account_path, /Connecter Gmail/
    assert_select "a.home-gmail", 0
  end

  test "offers to connect Gmail when no mailbox is linked, and is reachable from the account menu" do
    sign_in @user

    get mail_accounts_path

    assert_select ".tf-hint", /Aucune boîte n'est reliée/
    assert_select "dialog a[href=?]", new_mail_account_path, "Connecter Gmail"
    assert_select ".ps-popover a[href=?][data-turbo-frame='modal']", mail_accounts_path, "Boîte Gmail"
  end

  private

  def auth(scope:)
    OmniAuth::AuthHash.new(provider: "google_oauth2", uid: "123", info: { email: "lea@gmail.com" },
                           credentials: { token: "access-1", refresh_token: "refresh-1", expires_at: 1_800_000_000,
                                          scope: })
  end
end
