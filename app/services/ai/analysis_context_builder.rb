module Ai
  class AnalysisContextBuilder
    MAX_THREAD_ANALYSES = 8
    MAX_PROJECT_ANALYSES = 12

    # project : le projet qui sert de contexte (#148) ; sans lui, celui du mail s'il n'en a qu'un
    def initialize(email:, project: nil)
      @email = email
      @project = project
    end

    def call
      context = AnalysisContextEmailSelector.new(email: @email, project: @project).call
      context[:analyses] = previous_analyses(context)
      context[:attachments] = build_attachments(context[:projects], context[:project])
      context[:project_context_status] = project_context_status(context[:projects])

      build_request(context)
    end

    private

    def previous_analyses(context)
      email_ids = context[:emails].map(&:id)
      thread_email_ids = context[:thread_emails].map(&:id)

      thread_analyses = completed_analyses(email_ids & thread_email_ids)
                        .order(completed_at: :desc)
                        .limit(MAX_THREAD_ANALYSES)

      return thread_analyses.to_a unless context[:project]

      project_analyses = completed_analyses(email_ids - thread_email_ids)
                         .order(completed_at: :desc)
                         .limit(MAX_PROJECT_ANALYSES)

      (thread_analyses.to_a + project_analyses.to_a).uniq(&:id)
    end

    def completed_analyses(email_ids)
      EmailAnalysis.includes(:email)
                   .where(email_id: email_ids, status: "completed")
                   .where.not(summary: [nil, ""])
    end

    def build_attachments(projects, project)
      documents = @email.documents
      return omitted_attachments(documents) if projects.many?

      selected_documents = project ? documents.where(project_id: project.id) : documents
      AttachmentInputBuilder.new(email: @email, documents: selected_documents).call
    end

    def omitted_attachments(documents)
      AttachmentInputBuilder.new(
        email: @email,
        documents: documents,
        omitted_reason: "ambiguous_project_context"
      ).call
    end

    def project_context_status(projects)
      return "ambiguous" if projects.many?
      return "available" if projects.one?

      "unavailable"
    end

    def build_request(context)
      builder = AnalysisContextPayloadBuilder.new(email: @email)
      payload, snapshot = builder.call(context_payload_arguments(context))

      content = [{ type: "input_text", text: JSON.generate(payload) }]
      content.concat(context[:attachments][:parts])

      {
        input: [{ role: "user", content: content }],
        snapshot: snapshot
      }
    end

    def context_payload_arguments(context)
      context.slice(
        :messages,
        :project_messages,
        :analyses,
        :attachments,
        :project_context_status
      ).merge(projects: context[:project] ? [context[:project]] : [])
    end
  end
end
