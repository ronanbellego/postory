class AnalyzeDocumentJob < ApplicationJob
  queue_as :default

  discard_on ActiveRecord::RecordNotFound

  retry_on Ai::Errors::NetworkError, wait: 5.seconds, attempts: 3
  retry_on Ai::Errors::TemporaryApiError, wait: :polynomially_longer, attempts: 5
  retry_on ActiveRecord::Deadlocked, wait: 2.seconds, attempts: 3

  def perform(analysis_id)
    analysis = DocumentAnalysis.find(analysis_id)
    execute_analysis(analysis)
  rescue StandardError => error
    mark_failed(analysis, error)
    raise
  end

  private

  def execute_analysis(analysis)
    claimed = analysis.with_lock do
      return false if %w[running completed].include?(analysis.status)

      analysis.update!(
        status: "running",
        started_at: Time.current,
        completed_at: nil,
        error_message: nil
      )
      true
    end

    return unless claimed

    output = build_analyzer.call(analysis: analysis)
    validate_output!(output)

    analysis.update!(
      status: "completed",
      summary: output.fetch("summary"),
      result: output.fetch("result"),
      context_snapshot: output.fetch("context_snapshot"),
      provider: output.fetch("provider"),
      model: output.fetch("model"),
      prompt_version: output.fetch("prompt_version"),
      completed_at: Time.current,
      error_message: nil
    )
  end

  def build_analyzer
    Ai::DocumentAnalyzer.new
  end

  def validate_output!(output)
    valid = output.is_a?(Hash) &&
            output["summary"].is_a?(String) &&
            output["result"].is_a?(Hash) &&
            output["context_snapshot"].is_a?(Hash)

    raise Ai::Errors::ResponseError, "Invalid document analysis output" unless valid
  end

  def mark_failed(analysis, error)
    return unless analysis&.persisted?
    return if analysis.status == "completed"

    analysis.update!(
      status: "failed",
      completed_at: Time.current,
      error_message: "Échec de l'analyse documentaire (#{error.class})"
    )

    Rails.logger.error(
      "[AnalyzeDocumentJob] Analysis #{analysis.id} failed: #{error.class}"
    )
  end
end
