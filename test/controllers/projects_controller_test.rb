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
        assert_select ".home-btn[aria-disabled='true']", 1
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
    assert_redirected_to edit_project_labels_path(project, return_to: "dashboard")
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
    assert_select "h1", "Achat appartement" # l'onglet actif dit déjà qu'on est sur le Tableau de bord
    assert_select "h1", text: "Tableau de bord", count: 0
    assert_select ".ps-menu-item[aria-current='page'] .ps-menu-title", "Achat appartement"
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Tableau de bord"
  end

  test "shows the title and the kind of the project on a discreet line, without the invitation form (#152)" do
    @project.update!(kind: "achat_immo")
    sign_in @user

    get project_path(@project)

    assert_equal "Achat appartement · Achat immobilier", css_select("h1.db-context").text.squish
    assert_select "form[action=?]", project_invitations_path(@project), 0
  end

  test "lists every mail with suggestions to process, newest first, with the reading state of its thread (#175)" do
    read = attach_mail("<lu@n.fr>", "Compromis signé", 2.hours.ago, from_name: "Maître Claire")
    unread = attach_mail("<a-lire@n.fr>", "Offre de prêt", 1.hour.ago)
    attach_mail("<rien@n.fr>", "Sans suggestion", 30.minutes.ago)
    analysis = @project.email_analyses.create!(email: read, trigger_source: "manual", status: "completed")
    @project.thread_readings.create!(thread_key: read.message_id, email: read, email_analysis: analysis)
    suggestion_for(@project, read, title: "Signer")
    suggestion_for(@project, unread, title: "Relancer")
    suggestion_for(@project, unread, title: "Payer")
    sign_in @user

    get project_path(@project)

    assert_select "#dashboard-suggestions-title", "Suggestions à traiter"
    assert_select ".db-count", /3 suggestions/
    assert_select "[data-controller='dashboard'] details.db-mail[open]", 2
    assert_select ".db-list > li:nth-child(1) details.db-mail" do
      assert_select "summary a.db-mail-link[href=?][data-turbo-frame='modal']", project_email_path(@project, unread) do
        assert_select ".db-mail-from", "banque@credit.fr"
        assert_select ".db-mail-subject", "Offre de prêt"
      end
      assert_select "summary .db-mail-count", "2 suggestions"
      assert_select "summary time", "il y a 1 h"
      assert_select "summary .db-reading--unread", /À lire/
    end
    assert_select ".db-list > li:nth-child(2) details.db-mail" do
      assert_select ".db-mail-from", "Maître Claire"
      assert_select ".db-reading--read", /Lu/
    end
    assert_select "button[data-action='dashboard#expandAll']", "Tout déplier"
    assert_select "button[data-action='dashboard#collapseAll']", "Tout replier"
    assert_select ".db-empty", 0
    assert_select ".tl-watch", 0 # « À surveiller » est passé dans la Timeline
  end

  test "shows every suggestion, whatever the age of its mail (#175)" do
    old = attach_mail("<ancien@n.fr>", "Ancien", 3.months.ago)
    suggestion_for(@project, old, title: "Relancer le notaire")
    10.times { |i| attach_mail("<#{i}@n.fr>", "Mail #{i}", i.hours.ago) }
    sign_in @user

    get project_path(@project)

    assert_select "details.db-mail", 1
    assert_select ".db-item-title", "Relancer le notaire"
  end

  test "drops a mail once all its suggestions are processed, and keeps their state in all the mails (#175)" do
    email = attach_mail("<offre@n.fr>", "Offre de prêt", 1.hour.ago)
    suggestion_for(@project, email, title: "Signer", status: "accepted")
    suggestion_for(@project, email, title: "Payer", status: "rejected")
    sign_in @user

    get project_path(@project)

    assert_select "details.db-mail", 0
    assert_select ".db-suggestions .db-quiet", /Aucune suggestion à traiter/
    assert_select ".db-count", 0
    assert_select "turbo-frame#raw_emails[data-turbo-action='advance']" do
      assert_select "h2", "Tous les mails"
      assert_select "tr##{ActionView::RecordIdentifier.dom_id(email, :raw)} .raw-suggestions--partial",
                    "Partiellement validé"
    end
  end

  test "shows all the mails of the project with the filters of the raw data, which stay on the dashboard (#175)" do
    attach_mail("<offre@n.fr>", "Offre de prêt", 1.hour.ago)
    piece = attach_mail("<compromis@n.fr>", "Compromis", 2.hours.ago)
    @project.documents.create!(name: "Compromis.pdf", email: piece)
    sign_in @user

    get project_path(@project, filter: "pieces")

    assert_select "turbo-frame#raw_emails" do
      assert_select "a.lib-chip[href=?]", project_path(@project), text: /Tous les mails/
      assert_select "a.lib-chip--on[href=?]", project_path(@project, filter: "pieces"), text: /Avec pièces jointes/
      assert_select "a[href=?][data-turbo='false']", project_raw_emails_path(@project, filter: "pieces", format: :csv)
      assert_select ".raw-row", 1
      assert_select ".raw-row", text: /Compromis/
    end
  end

  test "lets accept or refuse the pending pieces and contacts of a mail, under the Library and the Directory (#172)" do
    email = @user.emails.create!(message_id: "<offre@n.fr>", subject: "Offre", sent_at: 1.hour.ago,
                                 from_address: "banque@credit.fr", from_name: "Banque Crédit")
    @project.project_emails.create!(email:, source: "label") # le contact de la banque reste en attente
    piece = @project.documents.create!(name: "Offre.pdf", file_type: "pdf", email:, status: "pending")
    added = @project.documents.create!(name: "Tableau.pdf", file_type: "pdf", email:)
    @project.documents.create!(name: "Pub.pdf", email:, status: "rejected")
    contact = @project.contacts.find_by!(address: "banque@credit.fr")
    sign_in @user

    get project_path(@project)

    assert_select ".db-count", /2 suggestions/
    assert_select ".db-view--library" do
      assert_equal [["Pièce jointe", "Offre.pdf", "PDF"], ["Pièce ajoutée", "Tableau.pdf", "PDF"]],
                   item_lines(".db-view--library")
      assert_select "form[action=?]", project_document_review_path(@project, piece) do
        assert_select "input[name=status][value=accepted]"
        assert_select "input[name=return_to][value=dashboard]"
        assert_select "button", "Ajouter à la Bibliothèque"
      end
      assert_select "form[action=?]", project_document_review_path(@project, added), 0
    end
    assert_select ".db-view--directory" do
      assert_equal [["Nouveau contact", "Banque Crédit", "Crédit"]], item_lines(".db-view--directory")
      assert_select "form[action=?] button", project_contact_review_path(@project, contact), count: 2
      assert_select "button", "Ajouter à l'Annuaire"
    end
  end

  test "invites to choose the Gmail labels of a project without mail (#152)" do
    @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    sign_in @user

    get project_path(@project)

    assert_select ".db-mail", 0
    assert_select ".db-empty a[href=?][data-turbo-frame='modal']", edit_project_labels_path(@project, return_to: "dashboard"),
                  text: "Choisir les libellés Gmail"
  end

  test "invites to connect Gmail first when no mailbox is linked (#152)" do
    sign_in @user

    get project_path(@project)

    assert_select ".db-empty a[href=?][data-turbo-frame='modal']", new_mail_account_path, text: "Connecter Gmail"
  end

  test "shows the suggestions of a mail by view and in the words of that view, with its pieces (#152, #175)" do
    travel_to Time.zone.local(2026, 12, 7, 10) do
      email = attach_mail("<compromis@n.fr>", "Compromis signé", 1.hour.ago, from_name: "Maître Claire")
      event = suggestion_for(@project, email, kind: "event", title: "Signature de l'acte",
                                              payload: { "starts_at" => "2027-01-15" })
      suggestion_for(@project, email, title: "Envoyer le RIB", payload: { "due_at" => "2026-12-12" })
      suggestion_for(@project, email, title: "Attente : Offre de prêt", payload: { "due_at" => "2026-12-09" })
      suggestion_for(@project, email, kind: "document", title: "Diagnostic", payload: { "filename" => "DPE.pdf" })
      suggestion_for(@project, email, kind: "amount", title: "Dépôt de garantie",
                                      payload: { "amount" => 25_000, "currency" => "EUR" })
      suggestion_for(@project, email, title: "Payer", status: "rejected")
      piece = @project.documents.create!(name: "Compromis.pdf", file_type: "pdf", email:)
      sign_in @user

      get project_path(@project)

      assert_select ".db-count", /4 suggestions/ # le montant n'est pas exploité dans cette version
      assert_select ".db-mail .db-views" do
        assert_select ".db-view-name", 2
        assert_select ".db-view--timeline" do
          assert_select ".db-view-name", "Timeline"
          assert_equal [["Événement", "Signature de l'acte", "15 janv. 2027"], ["À faire", "Envoyer le RIB", "échéance 12 déc."],
                        ["En attente", "Offre de prêt", "réponse attendue 9 déc."]], item_lines(".db-view--timeline")
          assert_select "form[action=?][data-turbo-frame='_top']", accept_project_suggestion_path(@project, event) do
            assert_select "input[name=return_to][value=dashboard]", 1
            assert_select "button", "Ajouter à la Timeline"
          end
          # L'intitulé ouvre le mail, où la suggestion est détaillée avec la lecture de l'agent
          assert_select "a.db-item-title[href=?][data-turbo-frame='modal']", project_email_path(@project, email), 3
          assert_select "button", text: "Ajouter à la Timeline", count: 3
          assert_select "button", text: "Refuser", count: 3
        end
        assert_select ".db-view--library" do
          assert_select ".db-view-name", "Bibliothèque"
          assert_equal [["Pièce ajoutée", "Compromis.pdf", "PDF"], ["Pièce citée", "DPE.pdf"]], item_lines(".db-view--library")
          assert_select "a[href=?][data-turbo-frame='modal']", project_document_path(@project, piece)
          assert_select "button", text: "Ajouter à la Timeline", count: 0
          assert_select "button", text: "Accepter", count: 1
          assert_select "button", text: "Refuser", count: 1
        end
      end
      assert_select ".db-views", text: /Dépôt de garantie/, count: 0
      assert_select ".db-view--directory", 0
    end
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_path(@other_project)

    assert_response :not_found
  end

  private

  # [nature, intitulé, précision] de chaque ligne d'un groupe de vue
  def item_lines(selector)
    css_select("#{selector} .db-item").map do |item|
      [".db-item-kind", ".db-item-title", ".db-item-detail"].filter_map { |part| item.at_css(part)&.text&.squish }
    end
  end

  def attach_mail(message_id, subject, sent_at, from_name: nil)
    email = @user.emails.create!(message_id:, subject:, sent_at:, from_name:,
                                 from_address: from_name ? "claire@notaire.fr" : "banque@credit.fr")
    @project.project_emails.create!(email:, source: "label")
    @project.contacts.pending.update_all(status: "accepted") # les contacts à valider ont leurs propres tests (#172)
    email
  end
end
