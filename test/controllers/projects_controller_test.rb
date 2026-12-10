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
    assert_select "h1.home-greeting", /\A(Bonjour|Bon après-midi|Bonsoir) Pauline\z/
    assert_select ".home-message"
    assert_select "title", "Accueil · Mes projets · Emailia.me"
    assert_select ".home-projects h2", "Vos projets"
    assert_select ".home-card.ps-glass:not(.home-card--archived)", 2
    assert_select "link[href*='fonts.googleapis.com']", 0
    assert_equal ["Location vacances", "Achat appartement"],
                 css_select(".home-card .home-card-title").map { |title| title.text.strip }
    assert_select ".home-card-title a", 0 # le nom n'est pas un lien
    assert_select ".home-card a.home-rename", 2
    assert_select ".home-card a.home-rename[href=?][data-turbo-frame='modal']", edit_project_path(@project)
    assert_no_match "Succession Martin", response.body
    assert_select ".home-grid > li:last-child a.home-create[href=?][data-turbo-frame='modal']", new_project_path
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
      assert_select ".home-card-title", "Achat appartement"
      assert_no_match "Achat immobilier", css_select(".home-card").text
      assert_equal [["2", "Mails"], ["1", "Tâche à faire"], ["1", "Pièce"], ["1", "À examiner"]],
                   css_select(".home-figure").map { |figure| [figure.at_css("dd").text, figure.at_css("dt").text] }
      assert_select ".home-figure--highlight dt", "À examiner"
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

    assert_equal ["Achat appartement", "Ancien achat"], css_select(".home-card-title").map { |title| title.text.strip.delete_suffix(" (archivé)") }
    assert_select ".home-card--archived .home-card-title .visually-hidden", "(archivé)"
  end

  test "renames a project from the home page, in a window" do
    sign_in @user

    get edit_project_path(@project), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog h2", "Renommer le projet"
    assert_select "form[action=?] input[name='project[title]'][value=?]", project_path(@project), "Achat appartement"
    assert_select "input[type=submit][value=?]", "Enregistrer"
    assert_select ".tf-hint", 0

    patch project_path(@project), params: { project: { title: "Achat rue des Lilas" } }
    assert_redirected_to root_path
    assert_equal "Le projet s'appelle désormais « Achat rue des Lilas ».", flash[:notice]
    assert_equal "Achat rue des Lilas", @project.reload.title

    patch project_path(@project), params: { project: { title: "" } }
    assert_response :unprocessable_content
    assert_select ".tf-errors", /n'a pas pu être renommé/
    assert_equal "Achat rue des Lilas", @project.reload.title
  end

  test "lets only the owner rename a project" do
    guest = User.create!(email: "paul@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project.memberships.create!(user: guest, role: "member")
    sign_in guest

    get root_path
    assert_select ".home-card-title", "Achat appartement"
    assert_select "a.home-rename", 0

    patch project_path(@project), params: { project: { title: "Piraté" } }
    assert_response :not_found
    get edit_project_path(@other_project)
    assert_response :not_found
    assert_equal "Achat appartement", @project.reload.title
  end

  test "greets by address a user without first name" do
    @user.update!(first_name: nil)
    sign_in @user

    get root_path

    assert_select "h1", /pauline@example\.com\z/
  end

  test "shows how to start, with Emilia, without projects" do
    newcomer = User.create!(email: "paul@example.com", password: "Password-123!", confirmed_at: Time.current)
    sign_in newcomer

    get root_path

    assert_select ".home-card", 0
    assert_select ".home-start img.home-start-img[alt='']" # Emilia, décorative
    assert_select ".home-start a.ps-pill[href=?][data-turbo-frame='modal']", new_project_path, text: /Créer un projet/
    assert_select ".home-welcome a.ps-pill[href=?]", new_mail_account_path, text: /Connecter Gmail/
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
      suggestion_for(@project, email, title: "Relancer la banque", payload: { "phase" => "Financement" })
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
                      ["À faire", "Relancer la banque"], ["Pièce citée", "DPE.pdf"]], lines
        # La phase proposée par l'agent (#197)
        assert_select ".tl-suggestion", text: /Relancer la banque/ do
          assert_select ".tl-phase[title='Phase proposée']", "Financement"
        end
        assert_select ".tl-suggestion .tl-phase", 1
        # Boutons communs (#225) : « Accepter », le détail en bulle, le titre de la suggestion pour les lecteurs d'écran
        assert_select "form[action=?][data-turbo-frame='_top']", accept_project_suggestion_path(@project, event) do
          assert_select "input[name=return_to][value=timeline]", 1
          assert_select "button.ps-action--primary[title=?]", "Ajouter à la Timeline",
                        text: "Accepter : Signature de l'acte"
        end
        assert_select "button[title=?]", "Ajouter à la Timeline", count: 3
        assert_select "button[title=Accepter]", 1 # la pièce citée se classe dans la Bibliothèque (#175)
        assert_select "button[title=Refuser]", 4
        # « Modifier » (#40) : l'événement et les tâches ; la pièce seulement citée n'a rien à corriger
        assert_select "a[data-turbo-frame=modal][title=?]", "Modifier avant d'accepter", count: 3
        assert_select "a[href=?]", edit_project_suggestion_path(@project, event, return_to: "timeline")
        # « Tout accepter » pour ce mail (#41)
        assert_select ".tl-suggestions-head form[action=?]", project_suggestion_acceptances_path(@project) do
          assert_select "input[name=email_id][value=?]", email.id.to_s
          assert_select "button", "Tout accepter"
        end
      end
      assert_select ".tl-suggestion", text: /Dépôt de garantie/, count: 0
      # En tête de la Timeline : le nombre, « Masquer » et « Tout accepter » après confirmation (#41)
      assert_select ".tl-suggestions-bar", text: /4 suggestions de l'agent/ do
        assert_select "button[data-action='timeline#toggleSuggestions']", "Masquer"
        assert_select "form[action=?][data-turbo-confirm=?]", project_suggestion_acceptances_path(@project),
                      "Accepter les 4 suggestions de l'agent ?"
      end
    end
  end

  test "shows an update proposed by the agent with the old value struck through (#230)" do
    travel_to Time.zone.local(2026, 12, 7, 10) do
      email = attach_mail("<report@n.fr>", "Report de la signature", 1.hour.ago)
      signature = @project.events.create!(kind: "event", title: "Signature de l'acte", starts_on: Date.new(2027, 1, 15))
      update = suggestion_for(@project, email, kind: "event", title: "Signature",
                                               payload: { "changes" => { "starts_on" => %w[2027-01-15 2027-01-22] } })
      update.update!(event: signature)
      sign_in @user

      get project_events_path(@project)

      assert_select "#timeline-mail-#{email.id} .tl-suggestion" do
        assert_select ".tl-suggestion-kind", "Mise à jour"
        assert_select ".tl-suggestion-title", "Signature de l'acte"
        assert_select ".tl-suggestion-detail del", "15 janv. 2027"
        assert_select ".tl-suggestion-detail", text: /début\s+15 janv\. 2027\s+→\s+22 janv\. 2027/
        assert_select "button[title=?]", "Mettre à jour"
      end
    end
  end

  test "shows the attachments and the new contacts to validate under their mail, without mention of the agent (#172, #249)" do
    email = attach_mail("<offre@n.fr>", "Offre de prêt", 1.hour.ago)
    piece = @project.documents.create!(name: "Offre.pdf", email:, status: "pending")
    email.update!(cc_addresses: ["julien@agence.fr"])
    contact = @project.contacts.create!(name: "Julien Morel", address: "julien@agence.fr", status: "pending")
    sign_in @user

    get project_events_path(@project)

    assert_select "#timeline-mail-#{email.id} .tl-suggestions" do
      assert_select ".tl-suggestions-title", "2 éléments à valider"
      assert_select ".tl-suggestion", text: /Pièce jointe\s*Offre\.pdf/
      assert_select ".tl-suggestion", text: /Nouveau contact\s*Julien Morel\s*julien@agence\.fr/
      assert_select "form[action=?] button[title=?]", project_document_review_path(@project, piece),
                    "Ajouter à la Bibliothèque"
      assert_select "form[action=?] button[title=?]", project_contact_review_path(@project, contact),
                    "Ajouter à l'Annuaire"
      assert_select "button[title=Refuser]", 2
    end
    assert_select ".tl-suggestions-bar", text: /2 éléments à valider\s+sous leurs mails/
    assert_select ".tl-suggestions-bar form[data-turbo-confirm=?]", "Accepter les 2 éléments à valider ?"
    assert_no_match(/agent/, css_select(".tl-suggestions-bar, .tl-suggestions").text)

    suggestion_for(@project, email, title: "Relancer la banque")
    get project_events_path(@project)

    assert_select "#timeline-mail-#{email.id} .tl-suggestions-title", "1 suggestion de l'agent · 2 éléments à valider"
    assert_select ".tl-suggestions-bar", text: /1 suggestion de l'agent et 2 éléments à valider/
    assert_select ".tl-suggestions-bar form[data-turbo-confirm=?]",
                  "Accepter la suggestion de l'agent et les 2 éléments à valider ?"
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
    @project.contacts.pending.update_all(status: "accepted") # contacts déjà validés (#172)
    email
  end
end
