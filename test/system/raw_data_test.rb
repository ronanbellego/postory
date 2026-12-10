require "application_system_test_case"

# Données brutes (#19) : retrouver un mail rattaché par erreur, le retirer du projet, puis l'y remettre
class RawDataTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @offre = @user.emails.create!(message_id: "<offre@example.com>", from_address: "banque@example.com",
                                  from_name: "Banque Martin", subject: "Offre de prêt", sent_at: 3.days.ago)
    @pub = @user.emails.create!(message_id: "<pub@example.com>", from_address: "promo@example.com",
                                from_name: "Magasin", subject: "Promotion de la semaine",
                                body_text: "Profitez de nos offres.", sent_at: 2.days.ago)
    [@offre, @pub].each { |email| @project.project_emails.create!(email:, source: "label") }
    @offre.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed",
                                  summary: "Offre de prêt reçue", result: { "amounts" => [{ "value" => 250_000 }] })
    sign_in @user
  end

  test "removes a wrong mail from its window, then puts it back from the removed mails" do
    visit project_raw_emails_path(@project)

    assert_selector "h1", text: "Données brutes"
    assert_selector ".raw-row", count: 2
    assert_selector ".raw-row", text: /Offre de prêt.*1 montant/m

    find(".lib-chip", text: "Avec montants").click
    assert_selector ".lib-chip[aria-current='true']", text: "Avec montants"
    assert_selector ".raw-row", count: 1
    find(".lib-chip", text: "Tous les mails").click
    # Turbo montre d'abord la page en cache (aperçu), puis la vraie : un clic dans l'aperçu serait annulé
    assert_no_selector "html[data-turbo-preview]"
    assert_selector ".raw-row", count: 2

    click_link "Promotion de la semaine"
    within("dialog[open]") do
      assert_text "Profitez de nos offres."
      find("summary", text: "Données brutes").click
      assert_text "<pub@example.com>"
      accept_confirm("Retirer « Promotion de la semaine » de ce projet ?") { click_button "Retirer de ce projet" }
    end

    assert_text "« Promotion de la semaine » a été retiré de ce projet."
    assert_no_selector "dialog[open]"
    assert_selector ".raw-row", count: 1
    assert_no_selector ".raw-row", text: "Promotion de la semaine"

    visit project_events_path(@project)
    assert_text "Offre de prêt"
    assert_no_text "Promotion de la semaine"

    visit project_raw_emails_path(@project, filter: "removed")
    within(".raw-row", text: "Promotion de la semaine") { click_button "Remettre dans ce projet" }
    assert_text "« Promotion de la semaine » est de nouveau dans ce projet."
    assert_no_selector ".raw-row"
    find(".lib-chip", text: "Tous les mails").click
    assert_selector ".raw-row", count: 2
  end

  test "erases the chosen mails for good, after confirmation (#165)" do
    visit project_raw_emails_path(@project)
    assert_button "Effacer la sélection", disabled: true

    find("input[aria-label='Choisir « Promotion de la semaine »']").check
    assert_button "Effacer la sélection (1)", disabled: false

    accept_confirm(/Effacer définitivement les mails choisis/) { click_button "Effacer la sélection (1)" }

    assert_text "1 mail en cours d'effacement."
    assert_no_text "Promotion de la semaine"
    assert_text "Offre de prêt"
  end

  test "chooses every mail shown with the box of the header (#165)" do
    visit project_raw_emails_path(@project)

    find("input[aria-label='Choisir tous les mails affichés']").check

    assert_button "Effacer la sélection (2)"
  end

  test "shows the raw data in the Tableau view of the Timeline, filters stay in it (#206)" do
    @project.events.create!(kind: "task", title: "Envoyer le RIB", status: "open", ends_on: 2.days.from_now)
    visit project_events_path(@project)

    click_button "Tableau"
    assert_selector ".ps-view[aria-pressed='true']", text: "Tableau"
    assert_selector "h2", text: "Données brutes"
    assert_selector ".raw-row", count: 2
    assert_no_selector ".tl-board"
    assert_no_selector "turbo-frame#raw_emails[busy]" # le cadre a fini de charger avant le clic
    wait_for_fonts # le tableau apporte du texte en serif : sa police peut arriver après la visite

    find(".lib-chip", text: "Avec montants").click
    assert_selector ".lib-chip[aria-current='true']", text: "Avec montants"
    assert_selector ".raw-row", count: 1
    assert_current_path project_events_path(@project)

    click_link "Offre de prêt"
    within("dialog[open]") { assert_text "Banque Martin" }
    find("button.ps-side-close").click

    click_button "Condensée"
    assert_selector ".tl-board", text: "Envoyer le RIB"
    assert_no_selector ".raw-table"
  end
end
