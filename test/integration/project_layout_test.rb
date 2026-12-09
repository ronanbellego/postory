require "test_helper"

class ProjectLayoutTest < ActionDispatch::IntegrationTest
  setup do
    @lea = User.create!(email: "lea@example.com", password: "Password-123!", first_name: "Léa", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement", kind: "achat_immo")
    Membership.create!(user: @lea, project: @project, role: "owner")
  end

  test "requires a signed-in user" do
    get project_events_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "shows the shared layout on the four native views, with the active tab" do
    sign_in @lea

    {
      project_path(@project) => "Tableau de bord",
      project_events_path(@project) => "Timeline",
      project_documents_path(@project) => "Bibliothèque",
      project_contacts_path(@project) => "Annuaire"
    }.each do |path, label|
      get path

      assert_response :success
      assert_select "nav[aria-label='Vues du projet'] a.ps-tab", 4
      assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", 1
      assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", text: label
      # Le Tableau de bord prend le titre du projet : l'onglet actif dit déjà quelle vue est ouverte (#152)
      assert_select "h1", text: (label == "Tableau de bord" ? /\A#{@project.title}/ : label)
    end
  end

  test "lists the Actions menu entries, even those not wired yet" do
    sign_in @lea
    get project_events_path(@project)

    assert_select ".ps-actions-menu .ps-pill", 5
    assert_select ".ps-actions-menu a.ps-pill[href='#{new_project_event_path(@project)}'][data-turbo-frame='modal']",
                  text: /Ajouter une tâche/
    assert_select ".ps-actions-menu .ps-pill", text: /Gérer le partage/, count: 0
    ["Rattacher un mail", "Importer un document", "Ajouter une note", "Exporter"].each do |label|
      assert_select ".ps-actions-menu .ps-pill[aria-disabled='true']", text: /#{label}/
    end
  end

  test "shows the top bar buttons and the conversation bar" do
    sign_in @lea
    get project_path(@project)

    assert_select "a[aria-label='Menu principal'][href=?]", root_path
    assert_select ".ps-popover a.ps-pill[href=?][data-turbo-frame='modal']", new_project_path, text: /Nouveau projet/
    assert_select "button[aria-label='Accès aux projets']"
    assert_select "button[aria-label^='Notifications']"
    assert_select "button[aria-label='Profil et paramètres']", text: "L"
    assert_select ".ps-convbar[data-controller~='search-assistant']"
    assert_select ".ps-convbar input#project-question:not([disabled])"
    assert_select ".ps-convbar form[data-action='submit->search-assistant#submit']"
    assert_select ".ps-convbar button[aria-label='Conversations précédentes']"
    assert_select ".ps-assistant-panel[hidden]"
    assert_select "nav.navbar-lewagon", 0
  end

  test "lists only the user's projects in the Projects menu, current one first" do
    other = User.create!(email: "paul@example.com", password: "Password-123!", confirmed_at: Time.current)
    hidden = Project.create!(title: "Projet de Paul")
    Membership.create!(user: other, project: hidden, role: "owner")
    second = Project.create!(title: "Succession")
    Membership.create!(user: @lea, project: second, role: "owner")
    sign_in @lea

    get project_path(@project)

    assert_select ".ps-popover .ps-menu-item .ps-menu-title", text: "Achat appartement"
    assert_select ".ps-popover .ps-menu-item .ps-menu-title", text: "Succession"
    assert_select ".ps-popover .ps-menu-item .ps-menu-title", text: "Projet de Paul", count: 0
    assert_select ".ps-menu-item[aria-current='page'] .ps-menu-title", text: "Achat appartement"
  end

  test "gives the home page its own top bar, without the views of a project" do
    sign_in @lea
    get root_path

    assert_response :success
    assert_select ".home-topbar .home-brand", "Emailia.me"
    assert_select ".home-topbar button[aria-label='Profil et paramètres']"
    assert_select "nav[aria-label='Vues du projet']", 0
    assert_select "nav.navbar-lewagon", 0
  end
end
