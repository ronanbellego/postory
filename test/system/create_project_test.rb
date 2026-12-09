require "application_system_test_case"

class CreateProjectTest < ApplicationSystemTestCase
  include GmailTestHelper
  include ActiveJob::TestHelper
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current, first_name: "Léa")
    sign_in @user
  end

  test "creates a first project from the home page and lands on its Timeline" do
    visit root_path
    assert_selector ".home-greeting", text: /Léa\z/
    assert_selector ".home-start"

    within(".home-start") { click_link "Créer un projet" }
    within("dialog[open]") do
      click_button "Créer le projet"
      assert_selector "#project_title:invalid" # le navigateur demande un titre avant d'envoyer
      fill_in "Titre du projet", with: "Achat de l'appartement"
      click_button "Créer le projet"
    end

    assert_text "Le projet « Achat de l'appartement » est créé."
    assert_project_timeline "Achat de l'appartement"
    assert_current_path project_events_path(@user.projects.sole)
  end

  test "with a linked mailbox, chooses the Gmail labels right after creating the project (#16)" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    labels = [gmail_label("Label_1", "Appartement", 12), gmail_label("Label_2", "Banque", 3)]

    with_gmail_labels(labels) do
      visit root_path
      click_link "Créer un projet"
      within("dialog[open]") do
        assert_text "Vous choisirez ensuite les libellés Gmail"
        fill_in "Titre du projet", with: "Achat de l'appartement"
        click_button "Créer le projet"
      end

      assert_text "Le projet « Achat de l'appartement » est créé. Choisissez les libellés Gmail qui l'alimentent."
      within("dialog[open]") do
        assert_selector "h2", text: "Libellés Gmail · Achat de l'appartement"
        check "Appartement"
        click_button "Enregistrer"
      end
      # Le serveur lit encore les libellés à l'enregistrement : on attend la page suivante avant de quitter le bloc
      assert_project_timeline "Achat de l'appartement"
    end

    project = @user.projects.sole
    assert_current_path project_events_path(project)
    assert_equal ["Appartement"], project.project_labels.pluck(:name)
    assert_enqueued_jobs 1, only: GmailLabelImportJob
  end

  test "without a linked mailbox, reminds to connect Gmail and still creates the project (#16)" do
    visit root_path
    click_link "Créer un projet"
    within("dialog[open]") do
      assert_link "Connecter Gmail", href: new_mail_account_path
      fill_in "Titre du projet", with: "Succession"
      click_button "Créer le projet"
    end

    assert_project_timeline "Succession"
  end

  test "opens the form from the projects menu and closes it without creating anything" do
    Project.create!(title: "Succession").memberships.create!(user: @user, role: "owner")
    visit root_path

    click_button "Accès aux projets"
    click_link "Nouveau projet"
    within("dialog[open]") { click_link "Annuler" }

    # Le cadre est vidé à l'événement « close », juste après la fermeture : on l'attend avant de rouvrir.
    # visible: :all, car un <dialog> fermé est invisible : sans cela, l'attente s'arrête dès la fermeture
    assert_no_selector "turbo-frame#modal dialog", visible: :all
    assert_equal 1, @user.projects.count
    click_link "Créer un projet"
    assert_selector "dialog[open] #project_title"
  end

  test "opens a view of a project from its card, the archived projects last" do
    achat = Project.create!(title: "Achat appartement")
    achat.memberships.create!(user: @user, role: "owner")
    ancien = Project.create!(title: "Ancien achat", status: "archived")
    ancien.memberships.create!(user: @user, role: "owner")
    visit root_path

    assert_equal ["Achat appartement", "Ancien achat"], all(".home-card-title").map { |title| title.text.sub(/\s*\(archivé\)\z/, "") }
    within(".home-card", text: "Achat appartement") do
      assert_selector ".home-figure", count: 4
      click_link "Bibliothèque"
    end
    assert_current_path project_documents_path(achat)
  end

  test "renames a project from its card on the home page" do
    Project.create!(title: "Succession").memberships.create!(user: @user, role: "owner")
    visit root_path

    assert_selector ".home-card-title", text: "Succession"
    assert_no_selector ".home-card-title a"
    click_link "Renommer Succession"
    within("dialog[open]") do
      fill_in "Titre du projet", with: "Succession de Jeanne"
      click_button "Enregistrer"
    end

    assert_text "Le projet s'appelle désormais « Succession de Jeanne »."
    assert_selector ".home-card-title", text: "Succession de Jeanne"
  end

  private

  # Un projet s'ouvre sur sa Timeline
  def assert_project_timeline(title)
    assert_selector "nav[aria-label='Vues du projet'] a[aria-current='page']", text: "Timeline"
    assert_current_path project_events_path(Project.find_by!(title:))
  end
end
