require "test_helper"

class ProjectLabelsControllerTest < ActionDispatch::IntegrationTest
  include GmailTestHelper
  include ActiveJob::TestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = create_project("Achat appartement")
    @account = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    @labels = [gmail_label("Label_1", "Appartement", 12), gmail_label("Label_2", "Banque", 3)]
    sign_in @user
  end

  test "offers the Gmail labels from the project card" do
    get root_path

    assert_select ".home-card-labels", /Aucun libellé Gmail choisi/
    assert_select "a.home-btn[href=?][data-turbo-frame='modal']", edit_project_labels_path(@project), text: /Libellés Gmail/
  end

  test "lists the labels of the mailbox, those of the project checked, with the other projects using them" do
    @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_1", name: "Appartement")
    create_project("Prêt immobilier").project_labels.create!(mail_account: @account, gmail_label_id: "Label_2",
                                                             name: "Banque")

    with_gmail_labels(@labels) { get edit_project_labels_path(@project) }

    assert_response :success
    assert_select "dialog h2", "Libellés Gmail · Achat appartement"
    assert_select "input[type=checkbox][value='Label_1'][checked]"
    assert_select "input[type=checkbox][value='Label_2']:not([checked])"
    assert_select ".tf-choice", /Appartement\s+12 fils/
    assert_select ".tf-choice", /Banque\s+3 fils\s+· aussi dans Prêt immobilier/
  end

  test "records the checked labels, drops the unchecked ones and ignores a label absent from the mailbox" do
    @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_1", name: "Appartement")

    with_gmail_labels(@labels) do
      patch project_labels_path(@project), params: { label_ids: ["", "Label_2", "Label_99"] }
    end

    assert_redirected_to root_path
    assert_match(/\ALes libellés du projet « Achat appartement » sont enregistrés\./, flash[:notice])
    assert_equal [%w[Label_2 Banque]], @project.project_labels.pluck(:gmail_label_id, :name)

    follow_redirect!
    assert_select ".home-card-labels", /Libellés : Banque/
  end

  test "starts importing the mails of the added labels only, in the background" do
    kept = @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_1", name: "Appartement")

    with_gmail_labels(@labels) do
      patch project_labels_path(@project), params: { label_ids: %w[Label_1 Label_2] }
    end

    added = @project.project_labels.find_by!(gmail_label_id: "Label_2")
    assert_enqueued_jobs 1, only: GmailLabelImportJob
    assert_enqueued_with(job: GmailLabelImportJob, args: [added])
    assert_not_equal kept, added
    assert_match(/L'import de leurs mails a commencé/, flash[:notice])
  end

  test "keeps the mails already attached when a label is removed" do
    label = @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_1", name: "Appartement")
    email = @user.emails.create!(message_id: "<1@n.fr>", from_address: "claire@notaire.fr")
    @project.project_emails.create!(email:, source: "label")

    with_gmail_labels(@labels) { patch project_labels_path(@project), params: { label_ids: [""] } }

    assert_not ProjectLabel.exists?(label.id)
    assert_equal [email], @project.emails.to_a
    assert_no_enqueued_jobs only: GmailLabelImportJob
    assert_no_match(/import/, flash[:notice])
  end

  test "unchecking every label leaves the project without any" do
    @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_1", name: "Appartement")

    with_gmail_labels(@labels) { patch project_labels_path(@project), params: { label_ids: [""] } }

    assert_empty @project.project_labels.reload
  end

  test "asks to connect Gmail first" do
    @account.update!(status: "error")

    get edit_project_labels_path(@project)

    assert_select "a[href=?]", new_mail_account_path, text: "Connecter Gmail"
    assert_select "dialog form", 0
  end

  test "says so when the mailbox has no label yet" do
    with_gmail_labels([]) { get edit_project_labels_path(@project) }

    assert_select ".tf-hint", /n'a encore aucun libellé/
  end

  test "explains that the mailbox must be linked again when Google refuses the access" do
    unavailable = GmailConnection::Unavailable.new("La boîte lea@gmail.com n'est plus accessible : reliez-la de nouveau.")

    with_gmail_labels(error: unavailable) { get edit_project_labels_path(@project) }

    assert_select ".gmail-failure", /n'est plus accessible/
    assert_select "a[href=?]", new_mail_account_path
  end

  test "says Gmail is unavailable for now without asking to link the mailbox again" do
    temporary = GmailConnection::Temporary.new("Gmail ne répond pas pour le moment (ServerError) : réessayez plus tard.")

    with_gmail_labels(error: temporary) { get edit_project_labels_path(@project) }

    assert_response :success
    assert_select ".gmail-failure", /ne répond pas pour le moment/
    assert_select "a[href=?]", new_mail_account_path, count: 0
    assert_equal "active", @account.reload.status
  end

  test "keeps the checked labels when Gmail is unavailable at saving time" do
    temporary = GmailConnection::Temporary.new("Gmail ne répond pas pour le moment (ServerError) : réessayez plus tard.")

    with_gmail_labels(error: temporary) { patch project_labels_path(@project), params: { label_ids: ["Label_1"] } }

    assert_redirected_to edit_project_labels_path(@project)
    assert_equal "Gmail ne répond pas pour le moment (ServerError) : réessayez plus tard.", flash[:alert]
  end

  test "keeps the projects of other users out of reach" do
    other = Project.create!(title: "Succession")

    get edit_project_labels_path(other)

    assert_response :not_found
  end

  private

  def create_project(title)
    Project.create!(title:).tap { |project| project.memberships.create!(user: @user, role: "owner") }
  end

  test "just after the creation of the project, comes back to its Timeline (#16)" do
    with_gmail_labels(@labels) { get edit_project_labels_path(@project, return_to: "project") }

    assert_select "dialog[data-modal-return-url-value=?]", project_events_path(@project)
    assert_select "dialog a.tl-link[href=?]", project_events_path(@project), text: "Annuler"
    assert_select "form input[type=hidden][name=return_to][value=project]"

    with_gmail_labels(@labels) do
      patch project_labels_path(@project), params: { label_ids: ["Label_1"], return_to: "project" }
    end

    assert_redirected_to project_events_path(@project)
    assert_equal ["Label_1"], @project.project_labels.pluck(:gmail_label_id)
  end

  test "ignores any other return address" do
    with_gmail_labels(@labels) { get edit_project_labels_path(@project, return_to: "https://exemple.fr") }

    assert_select "dialog[data-modal-return-url-value=?]", root_path
    assert_select "form input[name=return_to]", 0
  end

  test "from the project card, comes back to the home page" do
    with_gmail_labels(@labels) { get edit_project_labels_path(@project) }

    assert_select "dialog[data-modal-return-url-value=?]", root_path
    assert_select "form input[name=return_to]", 0
  end
end
