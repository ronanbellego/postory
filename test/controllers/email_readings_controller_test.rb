require "test_helper"

# « Lire le mail » dans la vue Tableau (#226) : l'agent lit la conversation du mail, depuis sa ligne
class EmailReadingsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include ReadingTestHelper

  setup do
    @lea = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = reading_project(@lea)
    @first = thread_mail(@project, "<1@n.fr>", sent_at: 2.days.ago)
    @reply = thread_mail(@project, "<2@n.fr>", sent_at: 1.day.ago, in_reply_to: "<1@n.fr>")
    @other = thread_mail(@project, "<3@n.fr>", sent_at: 1.day.ago)
    sign_in @lea
  end

  test "offers to read an unread mail from its line, when the agent is configured" do
    with_env("OPENAI_API_KEY" => "sk-test", "OPENAI_MODEL" => "gpt-test") { get project_raw_emails_path(@project) }

    assert_select "##{ActionView::RecordIdentifier.dom_id(@other, :raw)}" do
      assert_select ".raw-muted", "Pas encore lu"
      assert_select "form[action=?] button.ps-action", project_email_reading_path(@project, @other), /Lire le mail/
    end
  end

  test "offers nothing without an agent configured on the server" do
    with_env("OPENAI_API_KEY" => nil) { get project_raw_emails_path(@project) }

    assert_select ".raw-muted", "Pas encore lu"
    assert_select "button.raw-read", 0
  end

  test "has the whole conversation of the mail read, then shows it being read, without leaving the table" do
    assert_enqueued_jobs(1, only: AnalyzeEmailJob) do
      post project_email_reading_path(@project, @first), params: { filter: "amounts" }
    end

    assert_redirected_to project_raw_emails_path(@project, filter: "amounts")
    analysis = @project.email_analyses.sole
    assert_equal [@reply, "manual", @lea], [analysis.email, analysis.trigger_source, analysis.requested_by]
    assert_equal 1, ProjectReading.new(@project).unread_count # l'autre conversation reste à lire

    with_env("OPENAI_API_KEY" => "sk-test", "OPENAI_MODEL" => "gpt-test") { get project_raw_emails_path(@project) }
    assert_select ".raw-reading", count: 2, text: "Lecture en cours" # les deux mails du fil
    assert_select "button.raw-read", 1
  end

  test "does not read twice a conversation already being read" do
    post project_email_reading_path(@project, @other)

    assert_no_enqueued_jobs(only: AnalyzeEmailJob) { post project_email_reading_path(@project, @other) }
    assert_equal 1, @project.email_analyses.count
  end

  test "reads only the mails of the user's projects" do
    stranger = User.create!(email: "paul@example.com", password: "Password-123!", confirmed_at: Time.current)
    sign_in stranger

    post project_email_reading_path(@project, @other)

    assert_response :not_found
    assert_empty @project.email_analyses
  end
end
