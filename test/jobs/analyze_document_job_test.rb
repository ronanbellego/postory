require "test_helper"

class AnalyzeDocumentJobTest < ActiveJob::TestCase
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
    project = Project.create!(title: "Projet test")
    document = project.documents.create!(name: "Compromis.pdf")

    @analysis = DocumentAnalysis.create!(
      document: document,
      status: "queued"
    )
  end

  test "runs the analysis and stores its result" do
    analyzer = FakeAnalyzer.new(output: valid_output)

    perform_with(analyzer)

    @analysis.reload

    assert_equal "completed", @analysis.status
    assert_equal "Synthèse du compromis de vente", @analysis.summary
    assert_equal "Contrat de vente", @analysis.result["document_type"]
    assert_equal "openai", @analysis.provider
    assert_equal "test-model", @analysis.model
    assert @analysis.started_at.present?
    assert @analysis.completed_at.present?
    assert analyzer.called
    assert_equal @analysis, analyzer.received_analysis
  end

  test "does not rerun an analysis already completed" do
    @analysis.update!(
      status: "completed",
      summary: "Ancienne synthèse"
    )

    analyzer = FakeAnalyzer.new(output: valid_output)
    perform_with(analyzer)

    assert_not analyzer.called
    assert_equal "Ancienne synthèse", @analysis.reload.summary
    assert_equal "completed", @analysis.status
  end

  test "does not rerun an analysis already in progress" do
    @analysis.update!(status: "running")

    analyzer = FakeAnalyzer.new(output: valid_output)
    perform_with(analyzer)

    assert_not analyzer.called
    assert_equal "running", @analysis.reload.status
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

  test "rejects an invalid analyzer output" do
    analyzer = FakeAnalyzer.new(output: { "invalid" => true })

    assert_raises(Ai::Errors::ResponseError) do
      perform_with(analyzer)
    end

    assert_equal "failed", @analysis.reload.status
  end

  private

  def perform_with(analyzer)
    job = AnalyzeDocumentJob.new
    job.define_singleton_method(:build_analyzer) { analyzer }
    job.perform(@analysis.id)
  end

  def valid_output
    {
      "summary" => "Synthèse du compromis de vente",
      "result" => {
        "document_type" => "Contrat de vente",
        "parties" => [],
        "dates" => [],
        "amounts" => [],
        "obligations" => [],
        "clauses" => [],
        "conditions" => [],
        "risks" => [],
        "references" => [],
        "points_to_verify" => []
      },
      "context_snapshot" => { "document_id" => @analysis.document_id },
      "provider" => "openai",
      "model" => "test-model",
      "prompt_version" => "document_v1"
    }
  end
end
