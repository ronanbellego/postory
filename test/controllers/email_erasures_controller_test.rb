require "test_helper"

class EmailErasuresControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include ReadingTestHelper

  setup do
    @project = reading_project
    @user = @project.memberships.first.user
    @email = thread_mail(@project, "<1@n.fr>", sent_at: 2.days.ago)
    @kept = thread_mail(@project, "<2@n.fr>", sent_at: 1.day.ago)
    sign_in @user
  end

  test "offers the owner to choose mails in the raw data" do
    get project_raw_emails_path(@project)

    assert_select "form#raw-erase-form[action=?][data-turbo-confirm]", project_email_erasure_path(@project)
    assert_select "input[type=checkbox][name='email_ids[]'][form=raw-erase-form]", 2
    assert_select "button[data-selection-target=submit][disabled]", text: /Effacer la sélection/
  end

  test "takes the chosen mails out of the project at once and erases them in the background" do
    assert_enqueued_with(job: EraseEmailsJob, args: [@project, [@email.id]]) do
      post project_email_erasure_path(@project), params: { email_ids: [@email.id], filter: "pieces" }
    end

    assert_redirected_to project_raw_emails_path(@project, filter: "pieces")
    assert_equal "1 mail en cours d'effacement.", flash[:notice]
    assert_equal [@kept], @project.emails.to_a

    perform_enqueued_jobs
    assert_not Email.exists?(@email.id)
    assert Email.exists?(@kept.id)
  end

  test "ignores a mail of another project" do
    other = reading_project(User.create!(email: "max@example.com", password: "Password-123!"))
    stranger = thread_mail(other, "<3@n.fr>", sent_at: 1.day.ago)

    assert_no_enqueued_jobs do
      post project_email_erasure_path(@project), params: { email_ids: [stranger.id] }
    end
    assert_equal "Choisissez au moins un mail à effacer.", flash[:alert]
  end

  test "is reserved to the owner of the project" do
    member = User.create!(email: "marc@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project.memberships.create!(user: member, role: "member")
    sign_in member

    get project_raw_emails_path(@project)
    assert_select "#raw-erase-form", 0

    post project_email_erasure_path(@project), params: { email_ids: [@email.id] }
    assert_response :forbidden
    assert_equal 2, @project.emails.count
  end
end
