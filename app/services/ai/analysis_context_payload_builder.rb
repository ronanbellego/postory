require "json"

module Ai
  class AnalysisContextPayloadBuilder
    MAX_EMAIL_BODY_CHARS = 100_000
    MAX_THREAD_BODY_CHARS = 5_000
    MAX_PROJECT_BODY_CHARS = 3_000

    def initialize(email:)
      @email = email
    end

    def call(context)
      [
        context_payload(context),
        context_snapshot(context)
      ]
    end

    private

    def message_payload(message)
      email_payload(message, MAX_THREAD_BODY_CHARS, :last)
    end

    def project_message_payload(message)
      email_payload(message, MAX_PROJECT_BODY_CHARS, :last)
    end

    def current_email_payload
      email_payload(@email, MAX_EMAIL_BODY_CHARS, :first)
    end

    def email_payload(email, limit, position)
      fields = %w[
        id message_id in_reply_to from_name from_address
        to_addresses cc_addresses subject
      ]

      email.attributes.slice(*fields).symbolize_keys
           .merge(sent_at: email.sent_at&.iso8601)
           .merge(
             body: email_body(email, limit, position),
             body_truncated: email.body_text.to_s.length > limit
           )
    end

    def email_body(email, limit, position)
      body = email.body_text.to_s
      position == :first ? body.first(limit) : body.last(limit)
    end

    def context_payload(context)
      {
        analysis_date: Time.current.iso8601,
        project_context_status: context[:project_context_status],
        current_email: current_email_payload,
        previous_thread_messages: thread_payloads(context[:messages]),
        project_context_messages: project_payloads(context[:project_messages]),
        projects: context[:projects].map { |project| project_payload(project, thread_email_ids(context)) },
        previous_analyses: context[:analyses].map { |analysis| analysis_payload(analysis) },
        **payload_messages(context)
      }
    end

    def thread_payloads(messages)
      messages.map { |message| message_payload(message) }
    end

    def project_payloads(messages)
      messages.map { |message| project_message_payload(message) }
    end

    def payload_messages(context)
      {
        attachment_manifest: context[:attachments][:included],
        omitted_attachments: context[:attachments][:omitted]
      }
    end

    # Les décisions du fil passent en premier dans le contexte du projet (#230)
    def project_payload(project, thread_email_ids) = ProjectContextPayloadBuilder.new.call(project, thread_email_ids:)

    def thread_email_ids(context) = [@email.id, *context[:messages].map(&:id)]

    def analysis_payload(analysis)
      result = analysis.result.is_a?(Hash) ? analysis.result : {}

      {
        email_id: analysis.email_id,
        subject: analysis.email.subject,
        completed_at: analysis.completed_at&.iso8601,
        summary: analysis.summary,
        previous_facts: previous_facts(result)
      }
    end

    def previous_facts(result)
      result.slice("events", "deadlines", "tasks").transform_values { |items| Array(items).first(3) }
    end

    def context_snapshot(context)
      {
        email_id: @email.id,
        project_context_status: context[:project_context_status],
        **context_record_ids(context),
        included_attachment_ids: included_attachment_ids(context),
        omitted_attachments: context[:attachments][:omitted],
        built_at: Time.current.iso8601
      }
    end

    def context_record_ids(context)
      {
        project_ids: context[:projects].map(&:id),
        thread_email_ids: context[:messages].map(&:id),
        project_context_email_ids: context[:project_messages].map(&:id),
        previous_analysis_ids: context[:analyses].map(&:id)
      }
    end

    def included_attachment_ids(context)
      context[:attachments][:included].map { |item| item[:document_id] }
    end
  end
end
