module Ai
  class AnalysisRequester
    class EnqueueError < StandardError; end

    def initialize(email:, trigger_source:, requested_by: nil, project: nil, job: ::AnalyzeEmailJob)
      @email = email
      @project = project
      @trigger_source = trigger_source
      @requested_by = requested_by
      @job = job
    end

    def call
      validate_request!

      analysis = @email.email_analyses.create!(
        project: @project,
        trigger_source: @trigger_source,
        requested_by: @requested_by,
        status: "queued"
      )

      enqueue_analysis!(analysis)
      analysis
    end

    private

    def validate_request!
      raise ArgumentError, "Email must be persisted" unless @email&.persisted?

      unless EmailAnalysis::TRIGGER_SOURCES.include?(@trigger_source)
        raise ArgumentError, "Invalid analysis trigger source"
      end

      if @trigger_source == "manual" && @requested_by.nil?
        raise ArgumentError, "A user is required for a manual analysis"
      end

      raise ArgumentError, "Requesting user must be persisted" if
        @requested_by && !@requested_by.persisted?
    end

    def enqueue_analysis!(analysis)
      job = @job.perform_later(analysis.id)
      return if job&.successfully_enqueued?

      mark_enqueue_failure!(analysis)
      raise EnqueueError, "Unable to enqueue email analysis"
    rescue EnqueueError
      raise
    rescue StandardError => e
      mark_enqueue_failure!(analysis)
      raise EnqueueError, "Unable to enqueue email analysis", cause: e
    end

    def mark_enqueue_failure!(analysis)
      analysis.update!(
        status: "failed",
        completed_at: Time.current,
        error_message: "Impossible de mettre l'analyse en file d'attente"
      )
    end
  end
end
