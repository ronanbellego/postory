require "test_helper"
require "turbo/broadcastable/test_helper"

class EmailAnalysisBroadcastTest < ActiveJob::TestCase
  include Turbo::Broadcastable::TestHelper
  include ReadingTestHelper

  test "broadcasts the completed analysis to the email page" do
    project = reading_project
    email = thread_mail(project, "<broadcast@example.com>", sent_at: 1.day.ago)

    analysis = EmailAnalysis.create!(
      email: email,
      project: project,
      trigger_source: "automatic",
      status: "queued"
    )

    analyzer = Object.new
    analyzer.define_singleton_method(:call) do |analysis:|
      {
        "summary" => "Résumé actualisé",
        "result" => { "type" => "analysis" },
        "context_snapshot" => { "thread_messages" => 1 },
        "provider" => "openai",
        "model" => "test-model",
        "prompt_version" => "global_v1"
      }
    end

    job = AnalyzeEmailJob.new
    job.define_singleton_method(:build_analyzer) { analyzer }
    job.define_singleton_method(:build_suggestions) { |_analysis| nil }

    assert_turbo_stream_broadcasts([project, :email_analysis, email], count: 1) do
      job.perform(analysis.id)
    end

    assert_equal "completed", analysis.reload.status
    assert_equal "Résumé actualisé", analysis.summary
  end
end
