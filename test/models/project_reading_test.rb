require "test_helper"

class ProjectReadingTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  include ReadingTestHelper

  setup do
    @project = reading_project
    @first = thread_mail(@project, "<1@n.fr>", sent_at: 3.days.ago)
    @reply = thread_mail(@project, "<2@n.fr>", sent_at: 2.days.ago, in_reply_to: "<1@n.fr>")
    @other = thread_mail(@project, "<3@n.fr>", sent_at: 1.day.ago)
  end

  test "groups the mails of the project by conversation, keeping the most recent mail of each" do
    threads = ProjectReading.new(@project).threads

    assert_equal [@reply, @other].sort_by(&:id), threads.values.sort_by(&:id)
  end

  test "gives each mail the reading state of its thread" do
    assert_equal %w[unread unread unread], [@first, @reply, @other].map { |email| ProjectReading.new(@project).state_of(email) }

    ProjectReading.new(@project).start!(trigger_source: "manual")
    reading = ProjectReading.new(@project)
    assert_equal %w[reading reading reading], [@first, @reply, @other].map { |email| reading.state_of(email) }

    @project.thread_readings.find_by!(email: @reply).email_analysis.update!(status: "completed")
    @project.thread_readings.find_by!(email: @other).email_analysis.update!(status: "failed")
    reading = ProjectReading.new(@project)
    assert_equal %w[read read unread], [@first, @reply, @other].map { |email| reading.state_of(email) }

    newer = thread_mail(@project, "<4@n.fr>", sent_at: 1.hour.ago, in_reply_to: "<2@n.fr>") # le fil a bougé
    reading = ProjectReading.new(@project)
    assert_equal %w[unread unread], [@first, newer].map { |email| reading.state_of(email) }
  end

  test "leaves aside the mails removed from the project" do
    @project.project_emails.find_by(email: @other).update!(removed_at: Time.current)

    assert_equal [@reply], ProjectReading.new(@project).threads.values
  end

  test "reads every conversation to read, once, in the context of the project, one analysis per thread" do
    user = @project.memberships.first.user

    assert_enqueued_jobs 2, only: AnalyzeEmailJob do
      assert_equal 2, ProjectReading.new(@project).start!(trigger_source: "manual", requested_by: user)
    end

    analyses = @project.email_analyses.order(:email_id)
    assert_equal [@reply, @other], analyses.map(&:email)
    assert_equal [["manual", user, "queued"]], analyses.map { |a| [a.trigger_source, a.requested_by, a.status] }.uniq
    assert_equal 2, @project.thread_readings.count

    assert_no_enqueued_jobs(only: AnalyzeEmailJob) { assert_equal 0, ProjectReading.new(@project).start!(trigger_source: "manual", requested_by: user) }
  end

  test "shows the progress of the reading" do
    ProjectReading.new(@project).start!(trigger_source: "automatic")
    @reply.email_analyses.sole.update!(status: "completed")

    reading = ProjectReading.new(@project)

    assert_equal [1, 1, 2, 0], [reading.read_count, reading.in_progress_count, reading.total, reading.unread_count]
    assert reading.in_progress?
  end

  test "reads a conversation again when a mail arrived in it, or when its reading failed" do
    ProjectReading.new(@project).start!(trigger_source: "automatic")
    @project.email_analyses.update_all(status: "completed")
    assert_equal 0, ProjectReading.new(@project).unread_count

    newest = thread_mail(@project, "<4@n.fr>", sent_at: 1.hour.ago, in_reply_to: "<2@n.fr>")
    @other.email_analyses.sole.update!(status: "failed")

    assert_equal [newest, @other].sort_by(&:id), ProjectReading.new(@project).unread.values.sort_by(&:id)
  end

  test "reads by itself after a synchronization only when enabled and when few conversations are to read" do
    assert_no_enqueued_jobs(only: AnalyzeEmailJob) { ProjectReading.after_sync([@project]) }

    with_env("AI_AUTO_ANALYSIS_ENABLED" => "true", "AI_AUTO_READING_THRESHOLD" => "1") do
      assert_no_enqueued_jobs(only: AnalyzeEmailJob) { ProjectReading.after_sync([@project]) }
    end

    with_env("AI_AUTO_ANALYSIS_ENABLED" => "true") do
      assert_enqueued_jobs(2, only: AnalyzeEmailJob) { ProjectReading.after_sync([@project]) }
    end
    assert_equal ["automatic"], @project.email_analyses.distinct.pluck(:trigger_source)
  end

  test "no longer analyzes a mail when it is attached to a project" do
    assert_no_enqueued_jobs(only: AnalyzeEmailJob) { thread_mail(@project, "<5@n.fr>", sent_at: Time.current) }
  end

  test "deleting the project removes its readings and analyses" do
    ProjectReading.new(@project).start!(trigger_source: "automatic")

    assert_difference(-> { ThreadReading.count } => -2, -> { EmailAnalysis.count } => -2) { @project.destroy }
  end

  test "tells whether the agent is configured" do
    with_env("OPENAI_API_KEY" => nil, "OPENAI_MODEL" => nil) { assert_not ProjectReading.new(@project).agent_configured? }
    with_env("OPENAI_API_KEY" => "sk-test", "OPENAI_MODEL" => "gpt-test") { assert ProjectReading.new(@project).agent_configured? }
  end
end
