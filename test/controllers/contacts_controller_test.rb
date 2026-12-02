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

  test "shows organization cards and the contacts with their mail count and last exchange" do
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude-dubois.fr", role: "Notaire",
                              organization: "Étude Dubois", reviewed_at: Time.current)
    email = @user.emails.create!(message_id: "<1@example.com>", from_address: "claire@etude-dubois.fr",
                                 to_addresses: [@user.email], cc_addresses: ["voisin@gmail.com"],
                                 subject: "Projet de compromis", sent_at: Time.zone.local(Date.current.year, 10, 14, 10, 30))
    ProjectEmail.create!(project: @project, email: email)
    sign_in @user

    get project_contacts_path(@project)

    assert_select ".dir-counts", /2 contacts\s+·\s+1 organisation/
    assert_select ".dir-org", 2
    assert_select ".dir-org:first-child button.dir-org-filter[aria-pressed='false'][data-organization='Étude Dubois']",
                  "Étude Dubois"
    stats = css_select(".dir-org:first-child .dir-org-stats div").map { |stat| stat.text.squish }
    assert_equal ["fil 1", "mail 1", "pièce 0", "interlocuteur 1"], stats
    assert_select ".dir-org:first-child a.dir-org-site[href='https://etude-dubois.fr'][target='_blank'][rel~='noopener']"
    assert_select ".dir-org--others .dir-org-name", "Autres interlocuteurs"
    assert_select ".dir-org--others button[data-organization='']"
    assert_select ".dir-org--others a.dir-org-site", 0
    assert_select "tbody tr[data-organization='Étude Dubois']", 1
    assert_select "table.dir-table tbody tr", 2
    assert_select "tbody tr:first-child th .dir-name", "Claire Dubois"
    cells = css_select("tbody tr:first-child td").map { |cell| cell.text.strip }
    assert_equal ["Notaire", "Étude Dubois", "1", "14 oct."], cells
  end

  test "explains how the directory fills up when it is empty" do
    sign_in @user

    get project_contacts_path(@project)

    assert_select ".dir-empty", /se remplit avec les expéditeurs/
    assert_select "table", 0
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_contacts_path(@other_project)

    assert_response :not_found
  end
end
