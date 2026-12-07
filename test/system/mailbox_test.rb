require "application_system_test_case"

# Fenêtre « Boîte Gmail » : délier sa boîte (#164)
class MailboxTest < ApplicationSystemTestCase
  include GmailTestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @account = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active",
                                           refresh_token: "rafraichissement", last_synced_at: 5.minutes.ago)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_1", name: "Appartement")
    email = @user.emails.create!(message_id: "<offre@example.com>", from_address: "banque@example.com",
                                 subject: "Offre de prêt", sent_at: 2.days.ago, mail_account: @account)
    @project.project_emails.create!(email:, source: "label")
    sign_in @user
  end

  test "unlinks the mailbox from its window, keeps the mails and removes the labels of the projects" do
    visit root_path
    click_link "Gmail relié · lea@gmail.com"

    with_google_revocation do
      within("dialog[open]") do
        accept_confirm(/Délier lea@gmail.com \?/) { click_button "Délier cette boîte" }
        assert_text "La boîte lea@gmail.com est déliée"
        assert_text "Boîte déliée : Emailia.me n'y a plus accès"
        assert_link "Relier de nouveau"
        assert_no_button "Synchroniser maintenant"
      end
    end
    # L'accueil, derrière la fenêtre, est rechargé avec elle
    assert_link "Connecter Gmail"
    assert_no_text "Gmail relié"

    visit root_path
    assert_link "Connecter Gmail"
    find("button.home-card-toggle", text: "Achat appartement").click
    assert_text "Aucun libellé Gmail choisi"

    visit project_events_path(@project)
    assert_text "Offre de prêt"
  end
end
