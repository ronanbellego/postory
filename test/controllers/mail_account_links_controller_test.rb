require "test_helper"

class MailAccountLinksControllerTest < ActionDispatch::IntegrationTest
  include GmailTestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @account = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active",
                                           refresh_token: "rafraichissement")
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_1", name: "Appartement")
  end

  test "asks to sign in first" do
    delete mail_account_link_path(@account)

    assert_redirected_to new_user_session_path
    assert_equal "active", @account.reload.status
  end

  test "unlinks the mailbox and reopens the window with a message" do
    sign_in @user
    with_google_revocation { delete mail_account_link_path(@account) }

    assert_redirected_to mail_accounts_path
    assert_equal "La boîte lea@gmail.com est déliée : Emailia.me n'y a plus accès. Les mails déjà importés restent " \
                 "dans vos projets.", flash[:notice]
    assert_equal "revoked", @account.reload.status
    assert_empty @project.project_labels.reload
  end

  test "tells to remove the access in the Google account when Google did not confirm" do
    sign_in @user
    with_google_revocation(status: "503") { delete mail_account_link_path(@account) }

    assert_match(/Google n'a pas confirmé le retrait de l'accès : retirez-le aussi dans votre compte Google/,
                 flash[:alert])
    assert_equal "revoked", @account.reload.status
  end

  test "returns 404 for the mailbox of another user" do
    other = User.create!(email: "paul@example.com", password: "Password-123!", confirmed_at: Time.current)
    sign_in other
    delete mail_account_link_path(@account)

    assert_response :not_found
    assert_equal "active", @account.reload.status
  end
end
