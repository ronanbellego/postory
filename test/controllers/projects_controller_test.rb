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
    assert_select ".home-tagline", "Vous écrivez des mails, Emailia.me écrit l'histoire."
    assert_select ".home-hero .home-hero-art img.home-hero-img[alt='']"
    assert_select ".home-card[class='home-card']", 2 # plus de teinte par carte
    assert_select "link[href*='fonts.googleapis.com']", 0
    assert_equal ["2 projets", "Aucune suggestion à examiner", "Aucun point à vérifier", "Connecter Gmail"],
                 css_select(".home-chip").map { |chip| chip.text.strip }
    assert_equal ["Location vacances", "Achat appartement"],
                 css_select(".home-card .home-card-title").map { |title| title.text.strip }
    assert_select ".home-card a.home-open[href=?]", project_path(@project)
    assert_no_match "Succession Martin", response.body
    assert_select ".home-list > li:last-child a.home-create[href=?][data-turbo-frame='modal']", new_project_path
    assert_select ".home-topbar a[href=?][data-turbo-frame='modal']", new_project_path, text: /Nouveau projet/
    assert_select ".home-topbar button[aria-label^='Notifications']"
    assert_select "nav.navbar-lewagon", 0
  end

  test "shows the views, the sharing and the settings of a project in its folded card" do
    paul = User.create!(email: "paul@example.com", password: "Password-123!", confirmed_at: Time.current, first_name: "Paul")
    @project.memberships.create!(user: paul, role: "member")
    @project.update!(kind: "achat_immo")
    email = @user.emails.create!(message_id: "<1@example.com>", from_address: "notaire@etude.fr", subject: "Compromis",
                                 sent_at: 1.day.ago.change(hour: 10))
    ProjectEmail.create!(project: @project, email: email)
    sign_in @user

    get root_path

    details_id = ActionView::RecordIdentifier.dom_id(@project, :details)
    assert_select ".home-card[data-filters='active shared']" do
      assert_select "button.home-card-toggle[aria-expanded='false'][aria-controls=?]", details_id
      assert_select "##{details_id}[hidden]" do
        assert_select ".home-card-label", "Vues · Achat immobilier"
        assert_select "a.home-btn[href=?]", project_events_path(@project), text: "Timeline"
        assert_select "a.home-btn[href=?]", project_documents_path(@project), text: "Bibliothèque"
        assert_select "a.home-btn[href=?]", project_contacts_path(@project), text: "Annuaire"
        assert_select ".home-card-meta", "Dernier mail hier"
        assert_select ".home-avatar", 2
        assert_select ".home-share-summary", "Partagé avec 1 personne"
        assert_select "a.home-btn[href=?]", project_raw_emails_path(@project), text: /Données brutes/
        assert_select "a.home-btn[href=?][data-turbo-frame='modal']", new_project_invitation_path(@project),
                      text: /Régler le partage/
        assert_select ".home-btn[aria-disabled='true']", 2
      end
    end
    assert_select ".home-filter[aria-pressed='true']", "Tous"
    assert_select ".home-filter", 4
  end

  test "greets by address a user without first name" do
    @user.update!(first_name: nil)
    sign_in @user

    get root_path

    assert_select "h1", "Bonjour pauline@example.com"
  end

  test "shows only the create card and how to start, without projects" do
    newcomer = User.create!(email: "paul@example.com", password: "Password-123!", confirmed_at: Time.current)
    sign_in newcomer

    get root_path

    assert_select ".home-card", 0
    assert_select ".home-filter", 0
    assert_select ".home-list > li", 1
    assert_select ".home-create", text: /Créer un projet/
    assert_equal ["Aucun projet pour l'instant", "Rattachez vos mails à un projet", "Connecter Gmail"],
                 css_select(".home-chip").map { |chip| chip.text.strip }
  end

  test "opens the creation form in the window, or over the home page from its address" do
    sign_in @user

    get new_project_path, headers: { "Turbo-Frame" => "modal" }
    assert_select "turbo-frame#modal dialog form[action=?][data-turbo-frame='_top'] input[name='project[title]'][required]",
                  projects_path
    assert_select ".home-hero", 0

    get new_project_path
    assert_select ".home-hero"
    assert_select "turbo-frame#modal dialog form[action=?]", projects_path
    assert_select "turbo-frame#modal", 1
  end

  test "creates a project owned by its creator and opens its dashboard" do
    sign_in @user

    assert_difference -> { @user.projects.count }, 1 do
      post projects_path, params: { project: { title: "Succession de Jeanne" } }
    end

    project = @user.projects.find_by!(title: "Succession de Jeanne")
    assert_redirected_to project_path(project)
    assert_equal "owner", project.memberships.sole.role
    assert_equal "Le projet « Succession de Jeanne » est créé.", flash[:notice]
  end

  test "chains on the choice of the Gmail labels when a mailbox is linked (#16)" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    sign_in @user
    post projects_path, params: { project: { title: "Succession de Jeanne" } }

    project = @user.projects.find_by!(title: "Succession de Jeanne")
    assert_redirected_to edit_project_labels_path(project, created: 1)
    assert_equal "Le projet « Succession de Jeanne » est créé. Choisissez les libellés Gmail qui l'alimentent.",
                 flash[:notice]
  end

  test "opens the dashboard when the linked mailbox must be linked again (#16)" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "revoked")
    sign_in @user
    post projects_path, params: { project: { title: "Succession de Jeanne" } }

    assert_redirected_to project_path(@user.projects.find_by!(title: "Succession de Jeanne"))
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

  test "shows the dashboard of a project" do
    sign_in @user
    get project_path(@project)

    assert_response :success
    assert_select "h1", "Tableau de bord"
    assert_select ".ps-menu-item[aria-current='page'] .ps-menu-title", "Achat appartement"
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Tableau de bord"
  end

  test "shows the title and the kind of the project on a discreet line, without the invitation form (#152)" do
    @project.update!(kind: "achat_immo")
    sign_in @user

    get project_path(@project)

    assert_equal "Achat appartement · Achat immobilier", css_select(".db-context").text.squish
    assert_select "form[action=?]", project_invitations_path(@project), 0
    assert_select "#dashboard-last-email:empty"
    assert_select "#dashboard-view-suggestions:empty"
  end

  test "lists the latest mails of the dashboard with the reading state of their thread (#152)" do
    read = attach_mail("<lu@n.fr>", "Compromis signé", 2.hours.ago, from_name: "Maître Claire")
    unread = attach_mail("<a-lire@n.fr>", "Offre de prêt", 1.hour.ago)
    analysis = @project.email_analyses.create!(email: read, trigger_source: "manual", status: "completed")
    @project.thread_readings.create!(thread_key: read.message_id, email: read, email_analysis: analysis)
    sign_in @user

    get project_path(@project)

    assert_select ".db-mail", 2
    assert_select ".db-mail:nth-child(1)" do
      assert_select "a.db-mail-link[href=?][data-turbo-frame='modal']", project_email_path(@project, unread)
      assert_select ".db-mail-from", "banque@credit.fr"
      assert_select ".db-mail-subject", "Offre de prêt"
      assert_select "time", "il y a 1 h"
      assert_select ".db-reading--unread", /À lire/
    end
    assert_select ".db-mail:nth-child(2)" do
      assert_select ".db-mail-from", "Maître Claire"
      assert_select ".db-reading--read", /Lu/
    end
    assert_select "a.db-more[href=?]", project_events_path(@project), text: "Tous les mails dans la Timeline"
    assert_select ".db-empty", 0
  end

  test "invites to choose the Gmail labels of a project without mail (#152)" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    sign_in @user

    get project_path(@project)

    assert_select ".db-mail", 0
    assert_select ".db-empty a[href=?][data-turbo-frame='modal']", edit_project_labels_path(@project, created: 1),
                  text: "Choisir les libellés Gmail"
  end

  test "invites to connect Gmail first when no mailbox is linked (#152)" do
    sign_in @user

    get project_path(@project)

    assert_select ".db-empty a[href=?][data-turbo-frame='modal']", new_mail_account_path, text: "Connecter Gmail"
  end

  test "watches the next deadline and the late tasks, with links to the Timeline (#152)" do
    travel_to Time.zone.local(2026, 12, 7, 10) do
      @project.events.create!(kind: "task", status: "open", title: "Envoyer le RIB", ends_on: Date.new(2026, 12, 12))
      waiting = @project.events.create!(kind: "task", status: "open", title: "Attente : Offre de prêt",
                                        starts_on: Date.new(2026, 12, 1), ends_on: Date.new(2026, 12, 9))
      late = @project.events.create!(kind: "task", status: "open", title: "Appeler la banque",
                                     ends_on: Date.new(2026, 12, 6))
      sign_in @user

      get project_path(@project)

      assert_select ".db-task--next" do
        assert_select "a.db-task-title[href=?]", project_events_path(@project, anchor: "timeline-task-#{waiting.id}"),
                      text: "Offre de prêt"
      end
      assert_equal "Réponse attendue 9 déc. · dans 2 jours", css_select(".db-task--next .db-task-date").text.squish
      assert_select ".db-task--late", 1 do
        assert_select "a.db-task-title[href=?]", project_events_path(@project, anchor: "timeline-task-#{late.id}"),
                      text: "Appeler la banque"
      end
      assert_equal "Échéance 6 déc. · hier", css_select(".db-task--late .db-task-date").text.squish
    end
  end

  test "says there is nothing to watch nor to examine on a quiet project (#152)" do
    sign_in @user

    get project_path(@project)

    assert_select ".db-watch .db-quiet", "Aucune échéance à venir ni tâche en retard."
    assert_select ".db-suggestions .db-quiet", "Aucune suggestion à examiner."
  end

  test "counts the pending suggestions and links to the mails that carry them (#152)" do
    email = attach_mail("<offre@n.fr>", "Offre de prêt", 1.hour.ago)
    suggestion_for(@project, email, title: "Signer l'offre")
    suggestion_for(@project, email, title: "Envoyer le RIB")
    suggestion_for(@project, email, title: "Payer", status: "accepted")
    sign_in @user

    get project_path(@project)

    assert_select ".db-count", "2 suggestions à examiner"
    assert_select "a.db-more[href=?]", project_raw_emails_path(@project, filter: "suggestions"),
                  text: "Voir les mails qui en portent"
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
