class AnalyzeDocumentJob < ApplicationJob
  queue_as :default

  discard_on ActiveRecord::RecordNotFound

  retry_on Ai::Errors::NetworkError, wait: 5.seconds, attempts: 3
  retry_on Ai::Errors::TemporaryApiError, wait: :polynomially_longer, attempts: 5
  retry_on ActiveRecord::Deadlocked, wait: 2.seconds, attempts: 3

  # Champs du résultat de Ai::DocumentAnalyzer recopiés dans l'analyse ; un champ manquant fait échouer l'analyse
  RESULT_KEYS = %w[summary result context_snapshot provider model prompt_version].freeze

  def perform(analysis_id)
    analysis = DocumentAnalysis.find(analysis_id)
    execute_analysis(analysis)
  rescue StandardError => e
    mark_failed(analysis, e)
    raise
  end

  private

  def execute_analysis(analysis)
    return unless claim(analysis)

    output = build_analyzer.call(analysis: analysis)
    validate_output!(output)
    analysis.update!(status: "completed", completed_at: Time.current, error_message: nil,
                     **RESULT_KEYS.to_h { |key| [key.to_sym, output.fetch(key)] })
  end

  # Passe l'analyse en « running », sauf si elle l'est déjà ou si elle est terminée
  def claim(analysis)
    analysis.with_lock do
      next false if %w[running completed].include?(analysis.status)

      analysis.update!(status: "running", started_at: Time.current, completed_at: nil, error_message: nil)
    end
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
