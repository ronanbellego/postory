class AnalyzeEmailJob < ApplicationJob
  queue_as :default

  # Une analyse à la fois par projet (#148) : la lecture initiale d’un projet n’envoie pas 80 requêtes d’un coup
  limits_concurrency to: 1, key: ->(analysis_id) { EmailAnalysis.concurrency_key(analysis_id) }, duration: 15.minutes

  discard_on ActiveRecord::RecordNotFound
  retry_on Ai::Errors::NetworkError, wait: 5.seconds, attempts: 3
  retry_on Ai::Errors::TemporaryApiError, wait: :polynomially_longer, attempts: 5
  retry_on ActiveRecord::Deadlocked, wait: 2.seconds, attempts: 3

  def perform(analysis_id)
    analysis = EmailAnalysis.find(analysis_id)
    execute_analysis(analysis)
  rescue StandardError => e
    handle_execution_error(analysis, e)
    raise
  ensure
    if analysis&.project
      broadcast_email_analysis(analysis)
      # Progression de la lecture des conversations, sur la Timeline ouverte du projet (#148)
      ProjectReading.new(analysis.project).broadcast if analysis.thread_readings.exists?
    end
  end

  private

  def execute_analysis(analysis)
    execution = claim_analysis(analysis)
    return unless execution

    analyze_email(analysis) if execution == :analyze
    build_suggestions(analysis)
  end

  def analyze_email(analysis)
    output = build_analyzer.call(analysis: analysis)
    complete_analysis!(analysis, output)
  end

  def handle_execution_error(analysis, error)
    return unless analysis&.persisted?
    return if analysis.status == "completed"

    mark_analysis_failed!(analysis, error)
  end

  def claim_analysis(analysis)
    analysis.with_lock do
      return false if analysis.status == "running"
      return :suggestions_only if analysis.status == "completed"

      mark_analysis_running!(analysis)
      :analyze
    end
  end

  def mark_analysis_running!(analysis)
    analysis.update!(
      status: "running",
      started_at: Time.current,
      completed_at: nil,
      error_message: nil
    )
  end

  def build_analyzer
    Ai::EmailAnalyzer.new
  end

  def complete_analysis!(analysis, output)
    validate_output!(output)
    analysis.update!(completion_attributes(output))
  end

  def build_suggestions(analysis)
    Ai::SuggestionBuilder.new(analysis: analysis).call
  end

  def completion_attributes(output)
    result_attributes(output).merge(metadata_attributes(output))
  end

  def result_attributes(output)
    {
      status: "completed",
      summary: output.fetch("summary"),
      result: output.fetch("result"),
      context_snapshot: output.fetch("context_snapshot")
    }
  end

  def metadata_attributes(output)
    {
      provider: output_provider(output),
      model: output_model(output),
      prompt_version: output["prompt_version"],
      completed_at: Time.current,
      error_message: nil
    }
  end

  def output_provider(output)
    output["provider"].presence || "openai"
  end

  def output_model(output)
    output["model"].presence || Ai::Configuration.new.model.presence
  end

  def validate_output!(output)
    valid = output.is_a?(Hash) &&
            output["summary"].is_a?(String) &&
            output["result"].is_a?(Hash) &&
            output["context_snapshot"].is_a?(Hash)

    raise Ai::Errors::ResponseError, "Invalid email analysis output" unless valid
  end

  def mark_analysis_failed!(analysis, error)
    analysis.update!(
      status: "failed",
      completed_at: Time.current,
      error_message: "Échec de l'analyse (#{error.class})"
    )

    Rails.logger.error(
      "[AnalyzeEmailJob] Analysis #{analysis.id} failed: #{error.class}"
    )
  end

  def broadcast_email_analysis(analysis)
    latest_analysis = analysis.email.email_analyses
                              .where(project: [analysis.project, nil])
                              .order(created_at: :desc)
                              .first

    return unless latest_analysis

    Turbo::StreamsChannel.broadcast_replace_to(
      analysis.project,
      :email_analysis,
      analysis.email,
      target: "email-analysis",
      partial: "emails/analysis",
      locals: {
        analysis: latest_analysis,
        project: analysis.project
      }
    )
  end
end
