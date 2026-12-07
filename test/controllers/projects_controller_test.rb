require "test_helper"

class ProjectsControllerTest < ActionDispatch::IntegrationTest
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
        assert_select ".home-btn[aria-disabled='true']", 3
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
    assert_redirected_to edit_project_labels_path(project, created: 1)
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
    assert_select "h1", "Tableau de bord"
    assert_select ".ps-menu-item[aria-current='page'] .ps-menu-title", "Achat appartement"
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Tableau de bord"
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_path(@other_project)

    assert_response :not_found
  end
end
