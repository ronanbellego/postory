require "test_helper"

class ProjectReadingsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include ReadingTestHelper

  setup do
    @lea = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = reading_project(@lea)
    thread_mail(@project, "<1@n.fr>", sent_at: 2.days.ago)
    thread_mail(@project, "<2@n.fr>", sent_at: 1.day.ago, in_reply_to: "<1@n.fr>")
    thread_mail(@project, "<3@n.fr>", sent_at: 1.day.ago)
    sign_in @lea
  end

  test "offers on the Timeline to have the conversations read, saying what is sent to OpenAI" do
    with_env("OPENAI_API_KEY" => "sk-test", "OPENAI_MODEL" => "gpt-test") { get project_events_path(@project) }

    assert_select "#project-reading .tl-reading", /2 conversations à lire par l'agent/
    assert_select "#project-reading", /envoyés à OpenAI/
    assert_select "#project-reading form[action=?] button", project_reading_path(@project), "Faire lire par l'agent"
  end

  test "says the agent is not configured instead of offering the reading" do
    with_env("OPENAI_API_KEY" => nil) { get project_events_path(@project) }

    assert_select "#project-reading", /L'agent n'est pas encore configuré/
    assert_select "#project-reading form", 0
  end

  test "has every conversation to read read by the agent, then shows the progress" do
    assert_enqueued_jobs(2, only: AnalyzeEmailJob) { post project_reading_path(@project) }

    assert_redirected_to project_events_path(@project)
    assert_equal "L'agent lit 2 conversations : ses suggestions arrivent au fur et à mesure.", flash[:notice]
    assert_equal [["manual", @lea.id]], @project.email_analyses.distinct.pluck(:trigger_source, :requested_by_id)

    get project_events_path(@project)
    assert_select "#project-reading", /L'agent lit les conversations du projet : 0 sur 2 conversations/
    assert_select "#project-reading form", 0
  end

  test "does not read twice the conversations already being read" do
    post project_reading_path(@project)

    assert_no_enqueued_jobs(only: AnalyzeEmailJob) { post project_reading_path(@project) }
    assert_match(/déjà lues ou en cours de lecture/, flash[:notice])
  end

  test "keeps the projects of other users out of reach" do
    other = reading_project(User.create!(email: "marc@example.com", password: "Password-123!"))

    post project_reading_path(other)

    assert_response :not_found
  end
end
