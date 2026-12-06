require "test_helper"
require "turbo/broadcastable/test_helper"

class AnalyzeEmailJobTest < ActiveJob::TestCase
  include Turbo::Broadcastable::TestHelper
  include ReadingTestHelper
  class FakeAnalyzer
    attr_reader :called, :received_analysis

    def initialize(output: nil, error: nil)
      @output = output
      @error = error
      @called = false
    end

    def call(analysis:)
      @called = true
      @received_analysis = analysis
      raise @error if @error

      @output
    end
  end

  setup do
    user = User.create!(
      email: "pauline@example.com",
      password: "Password-123!",
      confirmed_at: Time.current
    )

    email = Email.create!(
      user: user,
      message_id: "<job-1@example.com>",
      from_address: "notaire@example.com"
    )

    @analysis = EmailAnalysis.create!(
      email: email,
      trigger_source: "automatic",
      status: "queued"
    )
  end

  test "runs the analysis and stores its result" do
    analyzer = FakeAnalyzer.new(output: valid_output)

    perform_with(analyzer)

    @analysis.reload

    assert_equal "completed", @analysis.status
    assert_equal "Analyse du dossier immobilier", @analysis.summary
    assert_equal "analysis", @analysis.result["type"]
    assert_equal "openai", @analysis.provider
    assert_equal "test-model", @analysis.model
    assert @analysis.started_at.present?
    assert @analysis.completed_at.present?
    assert analyzer.called
    assert_equal @analysis, analyzer.received_analysis
  end

  test "marks analysis as failed when analyzer raises" do
    analyzer = FakeAnalyzer.new(error: RuntimeError.new("Sensitive detail"))

    assert_raises(RuntimeError) { perform_with(analyzer) }

    @analysis.reload

    assert_equal "failed", @analysis.status
    assert_includes @analysis.error_message, "RuntimeError"
    assert_not_includes @analysis.error_message, "Sensitive detail"
    assert @analysis.completed_at.present?
  end

  test "resumes suggestion creation without rerunning a completed analysis" do
    @analysis.update!(
      status: "completed",
      summary: "Ancien résumé",
      result: valid_output.fetch("result")
    )
    analyzer = FakeAnalyzer.new(output: valid_output)
    suggestions_called = false

    job = AnalyzeEmailJob.new
    job.define_singleton_method(:build_analyzer) { analyzer }
    job.define_singleton_method(:build_suggestions) do |_analysis|
      suggestions_called = true
    end

    job.perform(@analysis.id)

    assert_not analyzer.called
    assert suggestions_called
    assert_equal "Ancien résumé", @analysis.reload.summary
    assert_equal "completed", @analysis.status
  end

  test "does not rerun an analysis already in progress" do
    @analysis.update!(status: "running")
    analyzer = FakeAnalyzer.new(output: valid_output)

    perform_with(analyzer)

    assert_not analyzer.called
    assert_equal "running", @analysis.reload.status
  end

  test "rejects an invalid analyzer output" do
    analyzer = FakeAnalyzer.new(output: { invalid: true })

    assert_raises(Ai::Errors::ResponseError) do
      perform_with(analyzer)
    end

    assert_equal "failed", @analysis.reload.status
  end

  test "tries again later when OpenAI limits the rate or is unavailable" do
    analyzer = FakeAnalyzer.new(error: Ai::Errors::TemporaryApiError.new(message: "Rate limit", status: 429))
    job = AnalyzeEmailJob.new(@analysis.id)
    job.define_singleton_method(:build_analyzer) { analyzer }

    assert_enqueued_with(job: AnalyzeEmailJob, args: [@analysis.id]) { job.perform_now }
    assert_equal "failed", @analysis.reload.status
  end

  test "runs one analysis at a time per project" do
    project = reading_project
    @analysis.update!(project:)

    assert_equal "project-#{project.id}", EmailAnalysis.concurrency_key(@analysis.id)
    assert_equal "analysis-0", EmailAnalysis.concurrency_key(0)
  end

  test "updates the reading progress on the Timeline of the project" do
    project = reading_project
    email = thread_mail(project, "<fil@n.fr>", sent_at: 1.day.ago)
    ProjectReading.new(project).start!(trigger_source: "automatic")
    analysis = project.email_analyses.sole

    assert_turbo_stream_broadcasts([project, :reading], count: 1) do
      analyzer = FakeAnalyzer.new(output: valid_output)
      job = AnalyzeEmailJob.new
      job.define_singleton_method(:build_analyzer) { analyzer }
      job.define_singleton_method(:build_suggestions) { |_analysis| nil }
      job.perform(analysis.id)
    end
    assert_equal email, project.thread_readings.sole.email
    assert_equal 1, ProjectReading.new(project).read_count
  end

  private

  def perform_with(analyzer)
    job = AnalyzeEmailJob.new
    job.define_singleton_method(:build_analyzer) { analyzer }
    job.perform(@analysis.id)
  end

  def valid_output
    {
      "summary" => "Analyse du dossier immobilier",
      "result" => { "type" => "analysis" },
      "context_snapshot" => { "thread_messages" => 1 },
      "provider" => "openai",
      "model" => "test-model",
      "prompt_version" => "global_v1"
    }
  end
end
