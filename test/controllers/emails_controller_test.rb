require "test_helper"

class EmailsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
    @email = @user.emails.create!(message_id: "<compromis@example.com>", from_address: "notaire@etude.example",
                                  from_name: "Me Bernard", to_addresses: ["pauline@example.com"],
                                  subject: "Compromis corrigé", body_text: "Bonjour,\n\nVoici le compromis.",
                                  sent_at: Time.zone.parse("2026-10-17 16:05"))
  end

  test "redirects to sign in when logged out" do
    @project.project_emails.create!(email: @email)
    get project_email_path(@project, @email)

    assert_redirected_to new_user_session_path
  end

  test "shows a mail attached to the project in a window" do
    @project.project_emails.create!(email: @email)
    @project.documents.create!(name: "Compromis corrigé.pdf", email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :success
    assert_select "turbo-frame#modal dialog.ps-side .ps-side-sheet h2", "Compromis corrigé"
    assert_select ".mail-facts", text: /Me Bernard.*notaire@etude\.example/m
    assert_select ".mail-facts", text: /Compromis corrigé\.pdf/
    assert_select ".mail-body", text: /Voici le compromis\./
  end

  test "shows the source mail of a piece even when the mail is not attached to the project" do
    @project.documents.create!(name: "Compromis corrigé.pdf", email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :success
  end

  test "analyzes the mail in the context of the open project" do
    @project.project_emails.create!(email: @email)
    sign_in @user

    assert_enqueued_jobs(1, only: AnalyzeEmailJob) { post analyze_project_email_path(@project, @email) }

    assert_equal [@project.id], @email.email_analyses.pluck(:project_id)
  end

  test "does not show the analysis made in the context of another project, nor its suggestion buttons" do
    [@project, @other_project].each { |project| project.project_emails.create!(email: @email) }
    @email.email_analyses.create!(project: @other_project, trigger_source: "automatic", status: "completed",
                                  summary: "Résumé tiré de la succession")
    mine = @email.email_analyses.create!(trigger_source: "automatic", status: "completed", summary: "Résumé ancien",
                                         created_at: 1.day.ago)
    mine.suggestions.create!(email: @email, kind: "task", status: "pending", source_type: "body", fingerprint: "a",
                             payload: { "title" => "Relancer la banque" })
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-analysis", /Résumé ancien/
    assert_select ".mail-analysis", text: /succession/, count: 0
    assert_select ".mail-suggestion", /Relancer la banque/
    assert_select ".mail-suggestion form", 0
  end

  test "shows the agent's suggestions with French labels and dates" do
    @project.project_emails.create!(email: @email)
    analysis = @email.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed",
                                             summary: "Le notaire fixe la signature.")
    analysis.suggestions.create!(email: @email, project: @project, kind: "event", status: "pending",
                                 source_type: "body", fingerprint: "e",
                                 payload: { "title" => "Signature", "starts_at" => "2026-10-20" })
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-analysis-header button", "Relire"
    assert_select ".mail-suggestion-kind", "Événement"
    assert_select ".mail-suggestion-status--pending", "À examiner"
    assert_select ".mail-suggestion", /20 octobre 2026/
    # Les mêmes boutons que dans la Timeline (#225) : « Accepter », le détail en bulle
    assert_select ".mail-suggestion-actions button.ps-action--primary[title=?]", "Ajouter à la Timeline", text: /\AAccepter/
  end

  test "keeps the history of what was accepted or refused, whatever the reading that proposed it (#175)" do
    @project.project_emails.create!(email: @email)
    first = @email.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed",
                                          created_at: 2.days.ago)
    latest = @email.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed")
    travel_to Time.zone.local(2026, 12, 7, 9, 30) do
      first.suggestions.create!(email: @email, project: @project, kind: "task", status: "accepted",
                                source_type: "body", fingerprint: "a", payload: { "title" => "Envoyer le RIB" })
    end
    travel_to Time.zone.local(2026, 12, 8, 14, 5) do
      latest.suggestions.create!(email: @email, project: @project, kind: "document", status: "rejected",
                                 source_type: "body", fingerprint: "b", payload: { "filename" => "DPE.pdf" })
    end
    latest.suggestions.create!(email: @email, project: @project, kind: "task", status: "pending",
                               source_type: "body", fingerprint: "c", payload: { "title" => "Signer" })
    other = @email.email_analyses.create!(project: @other_project, trigger_source: "manual", status: "completed",
                                          created_at: 1.day.ago)
    other.suggestions.create!(email: @email, project: @other_project, kind: "task", status: "rejected",
                              source_type: "body", fingerprint: "d", payload: { "title" => "Autre projet" })
    sign_in @user

    get project_email_path(@project, @email)

    # La dernière lecture garde toutes ses suggestions, avec leur détail et leur état, comme avant #175
    assert_equal %w[DPE.pdf Signer],
                 css_select(".mail-suggestions:not(.mail-decisions) .mail-suggestion-title").map(&:text).sort
    assert_select ".mail-suggestions:not(.mail-decisions) .mail-suggestion-status--rejected", "Refusée"
    assert_select ".mail-suggestions:not(.mail-decisions) .mail-suggestion-actions button", /\ARefuser : /
    assert_select "#email-decisions" do
      assert_select "h3", /Historique des décisions\s*\(2\)/
      assert_select ".mail-decision", 2
      assert_select ".mail-decision:nth-child(1)" do
        assert_select ".mail-suggestion-status--rejected", "Refusée"
        assert_select ".mail-suggestion-title", "DPE.pdf"
        assert_select ".mail-decision-date", "le 8 déc. 2026 à 14 h 05"
      end
      assert_select ".mail-decision:nth-child(2)" do
        assert_select ".mail-suggestion-status--accepted", "Acceptée"
        assert_select ".mail-suggestion-title", "Envoyer le RIB"
        assert_select ".mail-decision-date", "le 7 déc. 2026 à 09 h 30 · ajoutée à la Timeline"
      end
      assert_select ".mail-decision", text: /Autre projet/, count: 0
    end
  end

  test "shows no history while nothing was decided (#175)" do
    @project.project_emails.create!(email: @email)
    sign_in @user

    get project_email_path(@project, @email)

    assert_select "#email-decisions", 0
  end

  test "offers a first reading when the agent has not read the mail" do
    @project.project_emails.create!(email: @email)
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-analysis", /L'agent n'a pas encore lu ce mail/
    assert_select ".mail-analysis-header button", "Faire lire par l'agent"
  end

  test "returns 404 for a mail of another project" do
    @other_project.project_emails.create!(email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :not_found
  end

  test "returns 404 for a project of another user" do
    @other_project.project_emails.create!(email: @email)
    sign_in @user
    get project_email_path(@other_project, @email)

    assert_response :not_found
  end

  test "links each attachment to its window, without a link to the Timeline (#241)" do
    @project.project_emails.create!(email: @email)
    piece = @project.documents.create!(name: "Compromis.pdf", file_type: "pdf", email: @email)
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-pieces a[href=?]", project_document_path(@project, piece), "Compromis.pdf"
    assert_select ".dialog-elsewhere", count: 0
  end


  test "lists the user's projects of the mail and offers to remove it from this one (#19)" do
    @project.project_emails.create!(email: @email)
    second = Project.create!(title: "Travaux cuisine")
    second.memberships.create!(user: @user, role: "owner")
    second.project_emails.create!(email: @email)
    @other_project.project_emails.create!(email: @email) # projet d'un autre utilisateur : pas cité
    sign_in @user
    get project_email_path(@project, @email)

    assert_select ".mail-facts dd", text: "Achat appartement, Travaux cuisine"
    assert_select ".mail-facts dd strong", "Achat appartement"
    assert_select ".mail-facts", text: /Succession Martin/, count: 0
    # En haut à droite du panneau, une icône sans texte d'explication (#241)
    assert_select ".ps-side-actions form[action='#{project_email_removal_path(@project, @email)}']" \
                  "[data-turbo-frame='_top']:not([data-turbo-confirm])" do
      assert_select "button.ps-action--icon[title=?]", "Retirer de ce projet", text: "Retirer de ce projet"
      assert_select "input[name='_method']", count: 0
    end
    assert_select "body", text: /la synchronisation ne l'y remettra pas/, count: 0
  end

  test "offers to put back a mail removed from the project (#19)" do
    @project.project_emails.create!(email: @email, removed_at: Time.zone.parse("2026-12-05 10:00"))
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :success
    assert_select ".mail-facts dd", text: /Retiré de ce projet le 5 déc\. 2026/
    assert_select ".ps-side-actions form input[name='_method'][value='delete']"
    assert_select ".ps-side-actions button", "Remettre dans ce projet"
  end

  test "shows the mail, then the agent's reading in a card, without raw data nor JSON (#241)" do
    @project.project_emails.create!(email: @email, source: "label")
    @email.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed",
                                  summary: "Compromis reçu", result: { "amounts" => [{ "value" => 250_000 }] })
    sign_in @user
    get project_email_path(@project, @email)

    assert_select ".mail-body + .mail-agent-card #email-analysis", text: /Compromis reçu/
    assert_select "details", count: 0
    assert_select "body", text: /compromis@example\.com|250000/, count: 0
  end

  test "has no removal button for the source mail of a piece, which is not attached (#19)" do
    @project.documents.create!(name: "Compromis corrigé.pdf", email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_select ".ps-side-actions", count: 0
  end

  test "lets accept or refuse a pending attachment and a new contact in the window of the mail (#172)" do
    @project.project_emails.create!(email: @email)
    pending = @project.documents.create!(name: "Offre.pdf", email: @email, status: "pending")
    @project.documents.create!(name: "Pub.pdf", email: @email, status: "rejected")
    contact = @project.contacts.find_by!(address: "notaire@etude.example")
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-pieces li", text: /Offre\.pdf\s*À valider/
    assert_select ".mail-pieces li", text: /Pub\.pdf\s*Refusée/
    assert_select "form[action=?] button", project_document_review_path(@project, pending), count: 2
    assert_select "dt", "Nouveaux contacts"
    assert_select "form[action=?] button", project_contact_review_path(@project, contact, email_id: @email.id),
                  text: "Ajouter à l'Annuaire"
  end

  # #240 : une relecture ne repropose pas ce qu'une autre lecture a proposé ; la fenêtre le montre quand même
  test "shows what the reading found but another reading had already proposed, with its mail" do
    @project.project_emails.create!(email: @email)
    earlier_mail = @user.emails.create!(message_id: "<offre@example.com>", from_address: "banque@example.com",
                                        subject: "Offre de prêt", sent_at: 2.days.ago)
    @project.project_emails.create!(email: earlier_mail)
    payload = { "title" => "Envoyer le RIB" }
    earlier = earlier_mail.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed")
    earlier.suggestions.create!(email: earlier_mail, project: @project, kind: "task", status: "pending",
                                source_type: "body", payload:, fingerprint: Suggestion.fingerprint_for("task", payload))
    @email.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed",
                                  result: { "summary" => "Relance.", "tasks" => [payload] })
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-suggestions .mail-muted", /Pas de nouvelle suggestion/
    assert_select ".mail-known li", 1 do
      assert_select "strong", "Envoyer le RIB"
      assert_select ".mail-known-where", /À examiner sous le mail/
      assert_select "a[href=?][data-turbo-frame='modal']", project_email_path(@project, earlier_mail), "Offre de prêt"
    end
  end
end
