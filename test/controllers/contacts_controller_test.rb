require "test_helper"

class ContactsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
  end

  test "redirects to sign in when logged out" do
    get project_contacts_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "lists the contacts of the project" do
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example")
    sign_in @user
    get project_contacts_path(@project)

    assert_response :success
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Annuaire"
    assert_match "Claire Dubois", response.body
  end

  test "shows the views, the search, the organizations as filters and the contacts with their mails" do
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude-dubois.fr", role: "Notaire",
                              organization: "Étude Dubois")
    email = @user.emails.create!(message_id: "<1@example.com>", from_address: "claire@etude-dubois.fr",
                                 to_addresses: [@user.email], cc_addresses: ["voisin@gmail.com"],
                                 subject: "Projet de compromis", sent_at: Time.zone.local(Date.current.year, 10, 14, 10, 30))
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    sign_in @user

    get project_contacts_path(@project)

    assert_select ".ps-view-header h1", "Annuaire"
    assert_select ".ps-view-header .ps-views button.ps-view", 2
    assert_select ".ps-view[data-view='contacts'][aria-pressed='true']", "Contacts"
    assert_select ".ps-view[data-view='web'][aria-pressed='false']", "Toile des échanges"
    assert_select "input#directory-search[type=search]"
    assert_select ".dir-counts", /2 contacts\s+·\s+1 organisation/
    # Les organisations ne sont plus que des étiquettes de filtre, sans indicateurs ni site
    assert_select "button.dir-org-filter", 2
    assert_select "button.dir-org-filter[aria-pressed='false'][data-organization='Étude Dubois']", "Étude Dubois"
    assert_select "button.dir-org-filter[data-organization='']", "Autres interlocuteurs"
    assert_select ".dir-org-stats, .dir-org-site", 0
    assert_select "[data-directory-target='panel'][data-view='web'][hidden] .dir-web"
    assert_select ".dir-table tbody tr[data-search='Claire Dubois claire@etude-dubois.fr Notaire Étude Dubois']", 1
    assert_select ".dir-table tbody tr[data-organization='Étude Dubois']", 1
    assert_select "table.dir-table tbody tr", 2
    assert_select ".dir-table tbody tr:first-child th", "Claire Dubois"
    assert_select ".dir-table tbody tr:first-child td.dir-address", "claire@etude-dubois.fr"
    row = css_select(".dir-table tbody tr:first-child").first
    assert_equal ["Notaire", "Étude Dubois"], row.css("td:not(.dir-actions) > .dir-view").map { |cell| cell.text.strip }
    assert_equal ["1", "14 oct.", "14 oct."], row.css("button.dir-mails-toggle").map { |button| button.children.first.text.strip }
  end

  test "explains how the directory fills up when it is empty" do
    sign_in @user

    get project_contacts_path(@project)

    assert_select ".dir-empty", /se remplit avec les expéditeurs/
    assert_select "table", 0
  end

  test "opens the mails of a contact from its mail count, its first appearance and its last exchange" do
    first = @user.emails.create!(message_id: "<2@example.com>", from_address: "agence@agence-lilas.fr", from_name: "Julien Morel",
                                 subject: "Votre offre est acceptée", sent_at: Time.zone.local(Date.current.year, 10, 2, 18))
    later = @user.emails.create!(message_id: "<3@example.com>", from_address: "agence@agence-lilas.fr",
                                 subject: "Relance", sent_at: Time.zone.local(Date.current.year, 10, 9, 9))
    [later, first].each { |email| ProjectEmail.create!(project: @project, email: email) }
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    contact = @project.contacts.find_by!(address: "agence@agence-lilas.fr")
    @project.contacts.create!(name: "Gardien")
    sign_in @user

    get project_contacts_path(@project)

    assert_select "thead th", "Apparition dans le projet"
    link = ->(email) { project_email_path(@project, email) }
    dom = ->(prefix) { ActionView::RecordIdentifier.dom_id(contact, prefix) }
    assert_select "tr##{ActionView::RecordIdentifier.dom_id(contact)}" do
      assert_select "button[popovertarget='#{dom.call(:mails)}']", /2/
      assert_select "##{dom.call(:mails)}[popover] a[data-turbo-frame='modal']", 2 do |links|
        assert_equal [link.call(later), link.call(first)], links.pluck("href")
      end
      assert_select "button[popovertarget='#{dom.call(:first_mail)}']", /2 oct\./
      assert_select "##{dom.call(:first_mail)}[popover] a[href=?]", link.call(first), text: /Votre offre est acceptée/
      assert_select "button[popovertarget='#{dom.call(:last_mail)}']", /9 oct\./
      assert_select "##{dom.call(:last_mail)}[popover] a[href=?]", link.call(later), text: /Relance/
    end
    assert_select "tr", text: /Gardien/ do
      assert_select "td.dir-address", "—"
      assert_select "button.dir-mails-toggle", 0
    end
  end

  test "puts the fields of each row in its own form, with the values already used in the project" do
    @project.contacts.create!(address: "a@etude.fr", role: "Notaire", organization: "Étude Dubois")
    contact = @project.contacts.create!(address: "b@banque.fr")
    sign_in @user

    get project_contacts_path(@project)

    form_id = ActionView::RecordIdentifier.dom_id(contact, :form)
    assert_select "tr##{ActionView::RecordIdentifier.dom_id(contact)}" do
      assert_select "form##{form_id}[action=?]", project_contact_path(@project, contact)
      assert_select "input[name='contact[tag]']", 0
      %w[role organization].each { |field| assert_select "input[form='#{form_id}'][name='contact[#{field}]']" }
    end
    assert_select "dialog", 0
    assert_select "datalist#contact-roles option[value='Notaire']"
    assert_select "datalist#contact-organizations option[value='Étude Dubois']"
  end

  test "saves the role and the organization, ignores the tag, and refreshes the page" do
    contact = @project.contacts.create!(address: "b@banque.fr")
    sign_in @user

    patch project_contact_path(@project, contact), as: :turbo_stream,
                                                   params: { contact: { role: "Conseillère crédit", organization: "Banque Horizon",
                                                                        tag: "banque" } }

    contact.reload
    assert_equal ["Conseillère crédit", "Banque Horizon", nil], [contact.role, contact.organization, contact.tag]
    assert_equal "« b@banque.fr » a été mis à jour.", flash[:notice]
    assert_select "turbo-stream[action='refresh']"
  end

  test "explains why a contact could not be saved" do
    contact = @project.contacts.create!(address: "b@banque.fr")
    sign_in @user

    patch project_contact_path(@project, contact), params: { contact: { role: "x" * 61 } }

    assert_redirected_to project_contacts_path(@project)
    assert_match(/n'a pas pu être mis à jour.*Rôle/, flash[:alert])
    assert_nil contact.reload.role
  end

  test "cannot edit a contact of another project" do
    stranger = @other_project.contacts.create!(address: "paul@example.com")
    sign_in @user

    patch project_contact_path(@project, stranger), params: { contact: { role: "Voisin" } }
    assert_response :not_found

    sign_in @user
    patch project_contact_path(@other_project, stranger), params: { contact: { role: "Voisin" } }
    assert_response :not_found
    assert_nil stranger.reload.role
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_contacts_path(@other_project)

    assert_response :not_found
  end

  test "shows the sheet of a contact in the side panel, with its mails, pieces and tasks, each opening in it" do
    contact = @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example", role: "Notaire",
                                        organization: "Étude Dubois")
    email = @user.emails.create!(message_id: "<1@example.com>", from_address: "claire@etude.example",
                                 to_addresses: [@user.email], subject: "Projet d'acte",
                                 sent_at: Time.zone.local(Date.current.year, 3, 12, 9))
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    document = @project.documents.create!(name: "Projet d'acte.pdf", email: email, received_at: email.sent_at)
    task = @project.events.create!(kind: "task", title: "Signer le compromis", contact: contact, status: "open")
    sign_in @user

    get project_contact_path(@project, contact)

    assert_response :success
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Annuaire"
    assert_select "turbo-frame#modal dialog.ps-side[data-modal-return-url-value=?] .ps-side-sheet h2#contact-title",
                  project_contacts_path(@project, anchor: "contact_#{contact.id}"), text: "Claire Dubois"
    assert_select ".dir-sheet-subtitle", "Notaire · Étude Dubois"
    assert_select "a[href=?]", "mailto:claire@etude.example"
    assert_select "#contact-mails", "Mails · 1"
    # Chaque élément s'ouvre dans le même panneau
    assert_select "a[data-turbo-frame='modal'][href=?]", project_email_path(@project, email),
                  text: /Projet d'acte\s+Expéditeur · 12 mars/
    assert_select "a[data-turbo-frame='modal'][href=?]", project_document_path(@project, document), text: /Projet d'acte\.pdf/
    assert_select "a[data-turbo-frame='modal'][href=?]", project_event_path(@project, task),
                  text: /Signer le compromis\s+À faire/
  end

  test "shows a contact without name nor address, in the directory and on its sheet" do
    contact = @project.contacts.create!
    sign_in @user

    get project_contacts_path(@project)
    assert_response :success

    get project_contact_path(@project, contact)
    assert_response :success
    assert_select "h2#contact-title", "Contact sans nom"
  end

  test "shows empty sections for a contact without mails" do
    contact = @project.contacts.create!(name: "Paul Henry")
    sign_in @user

    get project_contact_path(@project, contact)

    assert_select ".dir-empty", 3
    assert_select ".dir-sheet-subtitle", "Rôle et organisation à préciser"
  end

  test "gives each organization a tone, the same on its tag, its rows and its nodes of the web" do
    notary = @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example", organization: "Étude Dubois")
    @project.contacts.create!(name: "Sophie Bernard", address: "sophie@banque.example", organization: "Banque Horizon")
    @project.contacts.create!(name: "Voisin", address: "voisin@example.com")
    email = @user.emails.create!(message_id: "<web@example.com>", from_address: notary.address,
                                 to_addresses: [@user.email], subject: "Projet d'acte", sent_at: 1.day.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    sign_in @user

    get project_contacts_path(@project)

    tone = css_select(".dir-org-filter[data-organization='Étude Dubois']").first["class"][/ps-tone--\d/]
    assert tone
    assert_select "tr##{ActionView::RecordIdentifier.dom_id(notary)} .dir-org.#{tone}", "Étude Dubois"
    assert_select ".dir-web-node.#{tone}", text: /Claire Dubois/
    other = css_select(".dir-org-filter[data-organization='Banque Horizon']").first["class"][/ps-tone--\d/]
    assert_not_equal tone, other
    # « Autres interlocuteurs » n'a pas de teinte
    assert_select ".dir-org-filter[data-organization='']:not(.ps-tone)", 1
  end

  test "links each contact of the directory to its sheet, by its address when it has no name" do
    named = @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example")
    unnamed = @project.contacts.create!(address: "inconnu@example.com")
    sign_in @user

    get project_contacts_path(@project)

    assert_select "a.dir-contact-link[data-turbo-frame='modal'][href=?]", project_contact_path(@project, named), text: "Claire Dubois"
    assert_select "a.dir-contact-link[data-turbo-frame='modal'][href=?]", project_contact_path(@project, unnamed),
                  text: "inconnu@example.com"
  end

  test "returns 404 for the sheet of a contact of another project" do
    stranger = @other_project.contacts.create!(name: "Inconnu")
    sign_in @user

    get project_contact_path(@project, stranger)
    assert_response :not_found

    sign_in @user
    get project_contact_path(@other_project, stranger)
    assert_response :not_found
  end

  test "draws the exchange web from real mails: the user at the center, each contact linking to its sheet" do
    @user.update!(first_name: "Pauline")
    colleague = User.create!(email: "stephen@example.com", password: "Password-123!", confirmed_at: Time.current,
                             first_name: "Stephen")
    @project.memberships.create!(user: colleague, role: "member")
    [["claire@etude.example", @user.email, ["stephen@example.com"]], [@user.email, "marc@banque.example", []],
     [@user.email, "claire@etude.example", []]].each_with_index do |(from, to, cc), index|
      email = @user.emails.create!(message_id: "<#{index}@example.com>", from_address: from, to_addresses: [to],
                                   cc_addresses: cc)
      ProjectEmail.create!(project: @project, email: email)
      @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    end
    claire = @project.contacts.find_by!(address: "claire@etude.example")
    claire.update!(name: "Claire Dubois", role: "Notaire")
    sign_in @user

    get project_contacts_path(@project)

    assert_select ".dir-web path.dir-web-line", 3
    # Le nombre de mails sur chaque trait, la teinte de l'organisation, les initiales en avatar (#203)
    assert_select ".dir-web-count", 3
    assert_select ".dir-web-count[title='2 mails']", "2"
    assert_select "span.dir-web-node--center .dir-web-avatar", "P"
    assert_select "a.dir-web-node .dir-web-avatar", "CD"
    assert_select "span.dir-web-node[data-action*='directory#highlight']", 2
    assert_select "span.dir-web-node--center", text: /Pauline\s+vous/
    assert_select "span.dir-web-node", text: /Stephen\s+membre/
    assert_select "a.dir-web-node[href=?]", project_contact_path(@project, claire), text: /Claire Dubois\s+Notaire/
    assert_select "a.dir-web-node", 2
    assert_select ".visually-hidden li", /Claire Dubois et Pauline : 2 mails/
  end

  test "explains the exchange web while no mail links two contacts" do
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example")
    sign_in @user

    get project_contacts_path(@project)

    assert_select ".dir-web", 0
    assert_select ".dir-empty", "La toile se dessine dès qu'un mail du projet relie deux personnes."
  end
end
