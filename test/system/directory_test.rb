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
    visit project_contacts_path(@project)

    assert_text "2 contacts · 2 organisations"
    within(".dir-orgs") do
      assert_selector ".dir-org", text: "Étude Dubois"
      assert_selector ".dir-org", text: "Agence Lilas"
    end
    within("table") do
      assert_selector "tbody tr", count: 2
      assert_selector "th", text: "Claire Dubois"
      assert_selector "td", text: "julien.morel@agence-lilas.fr", count: 0
      assert_selector "th", text: "julien.morel@agence-lilas.fr"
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
    within("tbody") do
      assert_selector "tr", count: 2
      assert_no_text "Sophie Bernard"
    end

    find(".dir-org-filter", text: "Autres interlocuteurs").click
    within("tbody") { assert_selector "tr", count: 1, text: "Voisin" }

    click_button "Tout afficher"
    assert_selector "tbody tr", count: 4
    assert_no_selector ".dir-org-filter[aria-pressed='true']"
  end
end
