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
    attach(email)
    visit project_contacts_path(@project)

    assert_text "2 contacts · 2 organisations"
    within(".dir-orgs") do
      assert_selector ".dir-org", text: "Étude Dubois"
      assert_selector ".dir-org", text: "Agence Lilas"
    end
    within(".dir-table") do
      assert_selector "tbody tr", count: 2
      assert_selector "th", text: "Claire Dubois"
      assert_selector "td[data-label='Rôle'], td[data-label='Organisation']", text: "julien.morel@agence-lilas.fr", count: 0
      assert_selector "tr", text: "julien.morel@agence-lilas.fr", count: 1
    end
  end

  test "filters the contacts by organization from its card" do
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

    find(".dir-org-filter", text: "Autres interlocuteurs").click
    within(".dir-table tbody") { assert_selector "tr", count: 1, text: "Voisin" }

    click_button "Tout afficher"
    assert_selector ".dir-table tbody tr", count: 4
    assert_no_selector ".dir-org-filter[aria-pressed='true']"
  end

  test "edits the role and the organization in the row, keeping the organization filter" do
    email = @user.emails.create!(message_id: "<pret@example.com>", from_address: "sophie@banque-horizon.fr",
                                 from_name: "Sophie Bernard", to_addresses: [@user.email], subject: "Votre offre de prêt",
                                 sent_at: 2.days.ago)
    attach(email)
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
    assert_selector ".dir-org", text: "Banque Horizon Lyon"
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
    [old, recent].each { |email| attach(email) }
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

  test "opens the sheet of a contact, then its mails, tasks, events and pieces in a window on the same page" do
    contact = @project.contacts.create!(name: "Claire Dubois", address: "claire@etude-dubois.fr", role: "Notaire")
    email = @user.emails.create!(message_id: "<acte@example.com>", from_address: "claire@etude-dubois.fr",
                                 to_addresses: [@user.email], subject: "Projet d'acte", sent_at: 5.days.ago)
    attach(email)
    @project.documents.create!(name: "Projet d'acte.pdf", file_type: "pdf", email: email, received_at: email.sent_at)
    @project.events.create!(kind: "task", title: "Relire le projet d'acte", contact: contact,
                                   ends_on: 3.days.from_now.to_date, status: "open")
    meeting = @project.events.create!(kind: "event", title: "Rendez-vous chez le notaire", contact: contact,
                                      starts_on: 10.days.from_now.to_date)
    visit project_contacts_path(@project)

    click_link "Claire Dubois"
    assert_selector "h1", text: "Claire Dubois"
    assert_selector "#contact-mails", text: /Mails · 1/i # la casse dépend du style

    sheet = current_path

    within("#contact-mails + .dir-sheet-list") { click_link "Projet d'acte" }
    within("dialog[open]") { assert_selector ".mail-facts", text: "claire@etude-dubois.fr" }
    close_window

    click_link "Relire le projet d'acte"
    within("dialog[open]") { assert_selector ".mail-facts", text: "À faire" }
    close_window

    click_link "Rendez-vous chez le notaire"
    within("dialog[open]") { assert_selector ".mail-facts", text: "Événement" }
    close_window

    # Le mail source d'une version s'ouvre dans la même fenêtre
    click_link "Projet d'acte.pdf"
    within("dialog[open]") do
      assert_selector ".dialog-list-main", text: "v1 · Projet d'acte.pdf"
      click_link "Projet d'acte"
      assert_selector "h2", text: "Projet d'acte"
      assert_selector ".mail-facts", text: "Pièces jointes"
    end
    close_window
    assert_current_path sheet

    # La fenêtre propose d'aller à la vue d'origine
    click_link "Rendez-vous chez le notaire"
    within("dialog[open]") { click_link "Voir dans la Timeline" }
    assert_current_path project_events_path(@project)
    assert_selector "#timeline-event-#{meeting.id}.tl-item--targeted", text: "Rendez-vous chez le notaire"
  end

  test "opens the sheet of a person from the exchange web" do
    email = @user.emails.create!(message_id: "<pret@example.com>", from_address: "marc@banque.fr",
                                 from_name: "Marc Lefèvre", to_addresses: [@user.email], subject: "Offre de prêt",
                                 sent_at: 2.days.ago)
    attach(email)
    marc = @project.contacts.find_by!(address: "marc@banque.fr")
    visit project_contacts_path(@project)

    within(".dir-web") { click_link "Marc Lefèvre" }

    assert_current_path project_contact_path(@project, marc)
    assert_selector "h1", text: "Marc Lefèvre"
  end

  private

  # Rattache un mail au projet et accepte les contacts qu'il apporte : sans validation, un contact tiré des
  # en-têtes n'est pas dans l'Annuaire (#172)
  def attach(email)
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted")
  end

  # Ferme la fenêtre, puis attend que son cadre soit vidé (un <dialog> fermé est invisible pour Capybara)
  def close_window
    within("dialog[open]") { find(".ps-dialog-close").click }
    assert_no_selector "turbo-frame#modal dialog", visible: :all
  end

  # Carrousel des organisations (contrôleur carousel, #123) : flèches affichées seulement si tout ne tient pas,
  # et désactivées en bout de piste
  test "scrolls the organizations with the arrows, disabled at both ends" do
    8.times do |index|
      @project.contacts.create!(name: "Contact #{index}", address: "contact#{index}@example.com",
                                organization: "Organisation #{index}")
    end
    visit project_contacts_path(@project)

    assert_selector ".dir-org", count: 8
    previous = "button[aria-label='Organisations précédentes']"
    following = "button[aria-label='Organisations suivantes']"
    assert_selector "#{previous}[disabled]"
    assert_selector "#{following}:not([disabled])"

    # Chaque clic avance d'une page, en défilement doux : on clique tant que la flèche reste active
    10.times { has_selector?("#{following}:not([disabled])", wait: 1) ? find(following).click : break }
    assert_selector "#{following}[disabled]"
    assert_selector "#{previous}:not([disabled])"
    assert page.evaluate_script(<<~JS)
      (() => { const t = document.querySelector(".dir-orgs"); return t.scrollLeft >= t.scrollWidth - t.clientWidth - 1 })()
    JS

    10.times { has_selector?("#{previous}:not([disabled])", wait: 1) ? find(previous).click : break }
    assert_selector "#{previous}[disabled]"
    assert_selector "#{following}:not([disabled])"
    assert page.evaluate_script("document.querySelector('.dir-orgs').scrollLeft <= 1")
  end

  test "hides the arrows when every organization fits" do
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude-dubois.fr", organization: "Étude Dubois")
    visit project_contacts_path(@project)

    assert_selector ".dir-org", text: "Étude Dubois"
    assert_no_selector "button[aria-label='Organisations suivantes']"
  end

  # Les champs d'une ligne de l'Annuaire n'ont pas de <label> visible : ils sont nommés par aria-label
  def row_field(label)
    find("input[aria-label='#{label}']")
  end
end
