require "application_system_test_case"

class DirectoryTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    sign_in @user
  end

  test "fills up with the people of an attached mail" do
    visit project_contacts_path(@project)
    assert_text "L'Annuaire est vide pour le moment."

    email = @user.emails.create!(message_id: "<compromis@example.com>", from_address: "claire.dubois@etude-dubois.fr",
                                 from_name: "Claire Dubois", to_addresses: [@user.email],
                                 cc_addresses: ["julien.morel@agence-lilas.fr"], subject: "Projet de compromis",
                                 sent_at: 2.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    visit project_contacts_path(@project)

    assert_text "2 contacts · 2 organisations"
    assert_selector ".dir-org-filter", text: "Étude Dubois"
    assert_selector ".dir-org-filter", text: "Agence Lilas"
    within(".dir-table") do
      assert_selector "tbody tr", count: 2
      assert_selector "th", text: "Claire Dubois"
      assert_selector "td[data-label='Rôle'], td[data-label='Organisation']", text: "julien.morel@agence-lilas.fr", count: 0
      assert_selector "tr", text: "julien.morel@agence-lilas.fr", count: 1
    end
  end

  test "filters the contacts by organization from its tag, and by a search without minding accents" do
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude-dubois.fr", organization: "Étude Dubois")
    @project.contacts.create!(name: "Clerc", address: "clerc@etude-dubois.fr", organization: "Étude Dubois")
    @project.contacts.create!(name: "Sophie Bernard", address: "sophie@banque-horizon.fr", organization: "Banque Horizon")
    @project.contacts.create!(name: "Voisin", address: "voisin@gmail.com")
    visit project_contacts_path(@project)
    assert_text "4 contacts"

    find(".dir-org-filter", text: "Étude Dubois").click

    assert_selector ".dir-org-filter[aria-pressed='true']", text: "Étude Dubois"
    assert_text "2 contacts · Étude Dubois"
    within(".dir-table tbody") do
      assert_selector "tr", count: 2
      assert_no_text "Sophie Bernard"
    end

    # Les organisations choisies s'additionnent
    find(".dir-org-filter", text: "Autres interlocuteurs").click
    assert_text "3 contacts · Étude Dubois, Autres interlocuteurs"
    within(".dir-table tbody") do
      assert_selector "tr", count: 3
      assert_no_text "Sophie Bernard"
    end

    # Un second clic retire une organisation ; « Effacer les filtres » retire les autres
    find(".dir-org-filter", text: "Autres interlocuteurs").click
    assert_selector ".dir-table tbody tr", count: 2
    click_button "Effacer les filtres"
    assert_selector ".dir-table tbody tr", count: 4
    assert_no_selector ".dir-org-filter[aria-pressed='true']"
    assert_no_button "Effacer les filtres"

    fill_in "Rechercher dans l'Annuaire", with: "etude"
    assert_text "2 contacts"
    within(".dir-table tbody") { assert_no_text "Sophie Bernard" }
    fill_in "Rechercher dans l'Annuaire", with: "banque"
    within(".dir-table tbody") { assert_selector "tr", count: 1, text: "Sophie Bernard" }
  end

  test "edits the role and the organization in the row, keeping the organization filter" do
    email = @user.emails.create!(message_id: "<pret@example.com>", from_address: "sophie@banque-horizon.fr",
                                 from_name: "Sophie Bernard", to_addresses: [@user.email], subject: "Votre offre de prêt",
                                 sent_at: 2.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude-dubois.fr", organization: "Étude Dubois")
    visit project_contacts_path(@project)

    find(".dir-org-filter", text: "Banque Horizon").click
    assert_text "1 contact · Banque Horizon"

    click_button "Modifier Sophie Bernard"
    assert_no_selector "dialog"
    row_field("Rôle de Sophie Bernard").set("Conseillère crédit")
    click_button "Enregistrer Sophie Bernard"

    within("tr", text: "Sophie Bernard") do
      assert_text "Conseillère crédit"
      assert_selector "td", text: "sophie@banque-horizon.fr"
      assert_no_selector "input[aria-label='Rôle de Sophie Bernard']"
    end
    assert_text "1 contact · Banque Horizon"

    click_button "Modifier Sophie Bernard"
    row_field("Organisation de Sophie Bernard").set("Banque Horizon Lyon")
    click_button "Enregistrer Sophie Bernard"
    assert_selector ".dir-org-filter", text: "Banque Horizon Lyon"
  end

  test "cancels an edit with Escape, restoring the values" do
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude-dubois.fr", role: "Notaire")
    visit project_contacts_path(@project)

    click_button "Modifier Claire Dubois"
    row_field("Rôle de Claire Dubois").set("Clerc")
    row_field("Rôle de Claire Dubois").send_keys(:escape)

    assert_no_selector "input[aria-label='Rôle de Claire Dubois']"
    within("tr", text: "Claire Dubois") { assert_text "Notaire" }
    click_button "Modifier Claire Dubois"
    assert_equal "Notaire", row_field("Rôle de Claire Dubois").value
  end

  test "opens the mails of a contact from its mail count, then one of them in a window" do
    old = @user.emails.create!(message_id: "<diag@example.com>", from_address: "marc@diag-habitat.fr",
                               to_addresses: [@user.email], subject: "Dossier de diagnostics", sent_at: 40.days.ago)
    recent = @user.emails.create!(message_id: "<diag2@example.com>", from_address: "marc@diag-habitat.fr",
                                  to_addresses: [@user.email], subject: "Facture", sent_at: 3.days.ago)
    [old, recent].each { |email| ProjectEmail.create!(project: @project, email: email) }
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    visit project_contacts_path(@project)
    assert_no_link "Dossier de diagnostics"

    click_button "voir les mails échangés avec marc@diag-habitat.fr"
    within(".dir-mails-panel:popover-open") do
      assert_selector "li", count: 2
      assert_selector "li:first-child", text: "Facture"
    end
    find("body").send_keys(:escape)
    assert_no_selector ".dir-mails-panel:popover-open"

    click_button "voir le mail où marc@diag-habitat.fr est apparu"
    within(".dir-mails-panel:popover-open") { click_link "Dossier de diagnostics" }

    within("dialog[open]") { assert_selector "h2", text: "Dossier de diagnostics" }
    assert_no_selector ".dir-mails-panel:popover-open"
    assert_current_path project_contacts_path(@project)
  end

  test "opens the sheet of a contact in the side panel, then its mails, tasks, events and pieces in the same panel" do
    contact = @project.contacts.create!(name: "Claire Dubois", address: "claire@etude-dubois.fr", role: "Notaire")
    email = @user.emails.create!(message_id: "<acte@example.com>", from_address: "claire@etude-dubois.fr",
                                 to_addresses: [@user.email], subject: "Projet d'acte", sent_at: 5.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    @project.documents.create!(name: "Projet d'acte.pdf", file_type: "pdf", email: email, received_at: email.sent_at)
    @project.events.create!(kind: "task", title: "Relire le projet d'acte", contact: contact,
                                   ends_on: 3.days.from_now.to_date, status: "open")
    meeting = @project.events.create!(kind: "event", title: "Rendez-vous chez le notaire", contact: contact,
                                      starts_on: 10.days.from_now.to_date)
    visit project_contacts_path(@project)

    open_sheet = lambda do
      within(".dir-table") { click_link "Claire Dubois" }
      within("dialog[open]") { assert_selector "h2", text: "Claire Dubois" }
    end

    open_sheet.call
    assert_current_path project_contacts_path(@project) # la fiche s'ouvre sans quitter l'Annuaire
    within("dialog[open]") do
      assert_selector "#contact-mails", text: /Mails · 1/i # la casse dépend du style
      within("#contact-mails + .dir-sheet-list") { click_link "Projet d'acte" }
      assert_selector ".mail-facts", text: "claire@etude-dubois.fr"
    end
    close_window

    open_sheet.call
    within("dialog[open]") do
      click_link "Relire le projet d'acte"
      assert_selector ".mail-facts", text: "À faire"
    end
    close_window

    open_sheet.call
    within("dialog[open]") do
      click_link "Rendez-vous chez le notaire"
      assert_selector ".mail-facts", text: "Événement"
    end
    close_window

    # Le mail source d'une version s'ouvre dans le même panneau
    open_sheet.call
    within("dialog[open]") do
      click_link "Projet d'acte.pdf"
      assert_selector ".dialog-list-main", text: "v1 · Projet d'acte.pdf"
      click_link "Projet d'acte"
      assert_selector "h2", text: "Projet d'acte"
      assert_selector ".mail-facts", text: "Pièces jointes"
    end
    close_window
    assert_current_path project_contacts_path(@project)

    # « Retour », sous le bouton de fermeture, ramène à la fiche ; il n'apparaît pas sur la fiche elle-même
    open_sheet.call
    assert_no_selector "dialog[open] .ps-side-back", visible: true
    within("dialog[open]") do
      click_link "Relire le projet d'acte"
      assert_selector ".mail-facts", text: "À faire"
      click_button "Retour"
      assert_selector "h2#contact-title", text: "Claire Dubois"
    end
    assert_no_selector "dialog[open] .ps-side-back", visible: true
    close_window

    # Le panneau propose d'aller à la vue d'origine
    open_sheet.call
    within("dialog[open]") { click_link "Rendez-vous chez le notaire" }
    within("dialog[open]") { click_link "Voir dans la Timeline" }
    assert_current_path project_events_path(@project)
    assert_selector "#timeline-event-#{meeting.id}.tl-item--targeted", text: "Rendez-vous chez le notaire"
  end

  test "opens the sheet of a person from the exchange web" do
    email = @user.emails.create!(message_id: "<pret@example.com>", from_address: "marc@banque.fr",
                                 from_name: "Marc Lefèvre", to_addresses: [@user.email], subject: "Offre de prêt",
                                 sent_at: 2.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    marc = @project.contacts.find_by!(address: "marc@banque.fr")
    visit project_contacts_path(@project)

    assert_no_selector ".dir-web"
    click_button "Toile des échanges"
    assert_selector ".ps-view[aria-pressed='true']", text: "Toile des échanges"
    assert_no_selector ".dir-table"
    within(".dir-web") { click_link "Marc Lefèvre", href: project_contact_path(@project, marc) }

    within("dialog[open]") { assert_selector "h2#contact-title", text: "Marc Lefèvre" }
    assert_current_path project_contacts_path(@project)
  end

  test "filters the exchange web by organization and search, keeping the members of the project" do
    email = @user.emails.create!(message_id: "<pret@example.com>", from_address: "marc@banque.fr",
                                 from_name: "Marc Lefèvre", to_addresses: [@user.email],
                                 cc_addresses: ["claire@etude-dubois.fr"], subject: "Offre de prêt", sent_at: 2.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    @project.contacts.find_by!(address: "marc@banque.fr").update!(organization: "Banque")
    @project.contacts.find_by!(address: "claire@etude-dubois.fr").update!(name: "Claire Dubois", organization: "Étude Dubois")
    visit project_contacts_path(@project)
    click_button "Toile des échanges"

    within(".dir-web") do
      assert_link "Marc Lefèvre"
      assert_link "Claire Dubois"
    end

    find(".dir-org-filter", text: "Banque").click
    within(".dir-web") do
      assert_link "Marc Lefèvre"
      assert_no_link "Claire Dubois"
      assert_selector ".dir-web-node--center" # vous, toujours affiché
    end

    find(".dir-org-filter", text: "Banque").click
    fill_in "Rechercher dans l'Annuaire", with: "claire"
    within(".dir-web") do
      assert_link "Claire Dubois"
      assert_no_link "Marc Lefèvre"
    end
  end

  test "brings out the exchanges of the hovered person on the web (#203)" do
    email = @user.emails.create!(message_id: "<pret@example.com>", from_address: "marc@banque.fr",
                                 from_name: "Marc Lefèvre", to_addresses: [@user.email], subject: "Offre de prêt",
                                 sent_at: 2.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    marc = @project.contacts.find_by!(address: "marc@banque.fr")
    visit project_contacts_path(@project)
    click_button "Toile des échanges"
    wait_for_web_animations

    # Au milieu de l'écran : en bas, la barre de conversation, fixe, recouvre la toile sur un petit écran (CI)
    node = find(".dir-web-node[data-key='contact-#{marc.id}']")
    scroll_to(node, align: :center)
    node.hover
    assert_selector ".dir-web.dir-web--focus"
    assert_selector ".dir-web-node.is-linked[data-key='contact-#{marc.id}']"
    assert_selector ".dir-web-node--center.is-linked"
    assert_selector ".dir-web-line.is-linked", visible: :all

    find("#directory-title").hover
    assert_no_selector ".dir-web--focus"
  end

  private

  # La toile apparaît en s'animant (#203) : survolée pendant l'animation, une personne ne ressort pas toujours sur la
  # CI, plus lente (#210). On attend que toutes ses animations soient finies.
  def wait_for_web_animations
    assert_selector ".dir-web"
    Timeout.timeout(Capybara.default_max_wait_time) do
      sleep 0.05 until page.evaluate_script(<<~JS)
        document.querySelector(".dir-web").getAnimations({ subtree: true }).every((a) => a.playState === "finished")
      JS
    end
  end

  # Ferme la fenêtre, puis attend que son cadre soit vidé (un <dialog> fermé est invisible pour Capybara)
  def close_window
    within("dialog[open]") { find(".ps-dialog-close").click }
    assert_no_selector "turbo-frame#modal dialog", visible: :all
  end

  # Les champs d'une ligne de l'Annuaire n'ont pas de <label> visible : ils sont nommés par aria-label
  def row_field(label)
    find("input[aria-label='#{label}']")
  end
end
