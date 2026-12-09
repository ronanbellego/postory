require "test_helper"

class ProjectsControllerTest < ActionDispatch::IntegrationTest
  include ReadingTestHelper

  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current,
                         first_name: "Pauline")
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
  end

  test "sends a visitor to sign in from the home page" do
    get root_path
    assert_redirected_to new_user_session_path

    get projects_path
    assert_redirected_to new_user_session_path
  end

  test "greets the user on the home page and lists only their projects, the most recent first" do
    recent = Project.create!(title: "Location vacances")
    recent.memberships.create!(user: @user, role: "owner")
    @project.update_columns(updated_at: 2.days.ago)
    sign_in @user

    get root_path

    assert_response :success
    assert_select ".home-topbar h1", "Bonjour Pauline"
    assert_select "title", "Accueil · Emailia.me"
    assert_select ".home-projects h2", "Vos projets"
    assert_select ".home-card[class='home-card']", 2 # plus de teinte par carte
    assert_select "link[href*='fonts.googleapis.com']", 0
    assert_equal ["Location vacances", "Achat appartement"],
                 css_select(".home-card .home-card-title").map { |title| title.text.strip }
    assert_select ".home-card-title a[href=?]", project_events_path(@project)
    assert_no_match "Succession Martin", response.body
    assert_select ".home-grid > li:last-child a.home-create[href=?][data-turbo-frame='modal']", new_project_path
    assert_select ".home-topbar a[href=?][data-turbo-frame='modal']", new_project_path, text: /Nouveau projet/
    assert_select ".home-topbar button[aria-label^='Notifications']"
    assert_select "nav.navbar-lewagon", 0
  end

  test "shows the key figures of a project and its three views on its card, without settings nor sharing" do
    paul = User.create!(email: "paul@example.com", password: "Password-123!", confirmed_at: Time.current, first_name: "Paul")
    @project.memberships.create!(user: paul, role: "member")
    @project.update!(kind: "achat_immo")
    email = attach_mail("<1@example.com>", "Compromis", 1.day.ago.change(hour: 10))
    attach_mail("<2@example.com>", "Offre", 2.days.ago)
    @project.events.create!(kind: "task", status: "open", title: "Envoyer le RIB")
    @project.events.create!(kind: "task", status: "done", title: "Signer")
    @project.documents.create!(name: "Compromis.pdf", email:)
    suggestion_for(@project, email, title: "Relancer le notaire")
    sign_in @user

    get root_path

    assert_select ".home-card" do
      assert_select ".home-card-kind", "Achat immobilier"
      assert_equal [["2", "Mails"], ["1", "Tâche à faire"], ["1", "Pièce"], ["1", "Suggestion à examiner"]],
                   css_select(".home-figure").map { |figure| [figure.at_css("dd").text, figure.at_css("dt").text] }
      assert_select ".home-figure--highlight dt", "Suggestion à examiner"
      assert_select ".home-card-meta", "Dernier mail hier"
      assert_equal %w[Timeline Bibliothèque Annuaire], css_select(".home-card-views a.home-view").map { |a| a.text.strip }
      assert_select "a.home-view[href=?]", project_events_path(@project)
      assert_select "a.home-view[href=?]", project_documents_path(@project)
      assert_select "a.home-view[href=?]", project_contacts_path(@project)
      assert_select "a[href=?]", project_raw_emails_path(@project), 0
      assert_select "a[href=?]", new_project_invitation_path(@project), 0
    end
  end

  test "puts the archived projects last, marked as such" do
    archived = Project.create!(title: "Ancien achat", status: "archived")
    archived.memberships.create!(user: @user, role: "owner")
    sign_in @user

    get root_path

    assert_equal ["Achat appartement", "Ancien achat"], css_select(".home-card-title").map { |title| title.text.strip }
    assert_select ".home-card--archived .home-card-kind", "Projet · Archivé"
  end

  test "greets by address a user without first name" do
    @user.update!(first_name: nil)
    sign_in @user

    get root_path

    assert_select "h1", "Bonjour pauline@example.com"
  end

  test "shows how to start, with Emilia, without projects" do
    newcomer = User.create!(email: "paul@example.com", password: "Password-123!", confirmed_at: Time.current)
    sign_in newcomer

    get root_path

    assert_select ".home-card", 0
    assert_select ".home-start img.home-start-img[alt='']" # Emilia, décorative
    assert_select ".home-start a.ps-pill[href=?][data-turbo-frame='modal']", new_project_path, text: /Créer un projet/
    assert_select ".home-projects a.ps-pill[href=?]", new_mail_account_path, text: /Connecter Gmail/
  end

  test "opens the creation form in the window, or over the home page from its address" do
    sign_in @user

    get new_project_path, headers: { "Turbo-Frame" => "modal" }
    assert_select "turbo-frame#modal dialog form[action=?][data-turbo-frame='_top'] input[name='project[title]'][required]",
                  projects_path
    assert_select ".home-projects", 0

    get new_project_path
    assert_select ".home-projects"
    assert_select "turbo-frame#modal dialog form[action=?]", projects_path
    assert_select "turbo-frame#modal", 1
  end

  test "creates a project owned by its creator and opens its Timeline" do
    sign_in @user

    assert_difference -> { @user.projects.count }, 1 do
      post projects_path, params: { project: { title: "Succession de Jeanne" } }
    end

    project = @user.projects.find_by!(title: "Succession de Jeanne")
    assert_redirected_to project_events_path(project)
    assert_equal "owner", project.memberships.sole.role
    assert_equal "Le projet « Succession de Jeanne » est créé.", flash[:notice]
  end

  test "chains on the choice of the Gmail labels when a mailbox is linked (#16)" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    sign_in @user
    post projects_path, params: { project: { title: "Succession de Jeanne" } }

    project = @user.projects.find_by!(title: "Succession de Jeanne")
    assert_redirected_to edit_project_labels_path(project, return_to: "project")
    assert_equal "Le projet « Succession de Jeanne » est créé. Choisissez les libellés Gmail qui l'alimentent.",
                 flash[:notice]
  end

  test "opens the Timeline when the linked mailbox must be linked again (#16)" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "revoked")
    sign_in @user
    post projects_path, params: { project: { title: "Succession de Jeanne" } }

    assert_redirected_to project_events_path(@user.projects.find_by!(title: "Succession de Jeanne"))
  end

  test "reminds in the creation form to connect Gmail when no mailbox is linked (#16)" do
    sign_in @user
    get new_project_path, headers: { "Turbo-Frame" => "modal" }

    assert_select ".tf-hint--gmail a[href=?]", new_mail_account_path, text: "Connecter Gmail"

    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    get new_project_path, headers: { "Turbo-Frame" => "modal" }

    assert_select ".tf-hint--gmail", 0
    assert_select ".tf-hint", /choisirez ensuite les libellés Gmail/
  end

  test "refuses a project without title, with a message in French" do
    sign_in @user

    assert_no_difference -> { Project.count } do
      post projects_path, params: { project: { title: "  " } }
    end

    assert_response :unprocessable_content
    assert_select "dialog .tf-errors li", "Titre doit être rempli(e)"
    assert_select ".home-card .home-card-title", "Achat appartement"
  end

  test "opens a project on its Timeline, the dashboard being gone" do
    sign_in @user
    get project_path(@project)

    assert_redirected_to project_events_path(@project)
    follow_redirect!
    assert_select "nav[aria-label='Vues du projet'] a", %w[Timeline Bibliothèque Annuaire].size
    assert_select "nav[aria-label='Vues du projet'] a", text: "Tableau de bord", count: 0
  end

  test "invites to choose the Gmail labels from the Timeline of a project without mail" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-start a[href=?][data-turbo-frame='modal']", edit_project_labels_path(@project, return_to: "project"),
                  text: "Choisir les libellés Gmail"
  end

  test "invites to connect Gmail first from the Timeline when no mailbox is linked" do
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-start a[href=?][data-turbo-frame='modal']", new_mail_account_path, text: "Connecter Gmail"
  end

  test "shows the suggestions to examine under their mail in the Timeline, in the words of their view" do
    travel_to Time.zone.local(2026, 12, 7, 10) do
      email = attach_mail("<compromis@n.fr>", "Compromis signé", 1.hour.ago, from_name: "Maître Claire")
      quiet = attach_mail("<offre@n.fr>", "Offre de prêt", 2.hours.ago)
      event = suggestion_for(@project, email, kind: "event", title: "Signature de l'acte",
                                              payload: { "starts_at" => "2027-01-15" })
      suggestion_for(@project, email, title: "Envoyer le RIB", payload: { "due_at" => "2026-12-12" })
      suggestion_for(@project, email, kind: "document", title: "Diagnostic", payload: { "filename" => "DPE.pdf" })
      suggestion_for(@project, email, kind: "amount", title: "Dépôt de garantie", payload: { "amount" => 25_000 })
      suggestion_for(@project, email, title: "Payer", status: "rejected")
      sign_in @user

      get project_events_path(@project)

      assert_select "#timeline-mail-#{quiet.id} .tl-suggestions", 0
      assert_select "#timeline-mail-#{email.id} .tl-suggestions" do
        # Le montant n'a pas encore de vue, la suggestion refusée n'est plus à examiner
        lines = css_select(".tl-suggestion").map do |item|
          %w[kind title detail].filter_map { |part| item.at_css(".tl-suggestion-#{part}")&.text&.squish }
        end
        assert_equal [["Événement", "Signature de l'acte", "15 janv. 2027"], ["À faire", "Envoyer le RIB", "échéance 12 déc."],
                      ["Pièce citée", "DPE.pdf"]], lines
        assert_select "form[action=?][data-turbo-frame='_top']", accept_project_suggestion_path(@project, event) do
          assert_select "input[name=return_to][value=timeline]", 1
          assert_select "button", "Ajouter à la Timeline"
        end
        assert_select "button", text: "Ajouter à la Timeline", count: 2
        assert_select "button", text: "Accepter", count: 1 # la pièce citée se classe dans la Bibliothèque (#175)
        assert_select "button", text: "Refuser", count: 3
      end
      assert_select ".tl-suggestion", text: /Dépôt de garantie/, count: 0
    end
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_path(@other_project)

    assert_response :not_found
  end

  private

  def attach_mail(message_id, subject, sent_at, from_name: nil)
    email = @user.emails.create!(message_id:, subject:, sent_at:, from_name:,
                                 from_address: from_name ? "claire@notaire.fr" : "banque@credit.fr")
    @project.project_emails.create!(email:, source: "label")
    email
  end
end
