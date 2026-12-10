module Ai
  # Contexte d'un projet envoyé à l'agent avec un mail à lire : ses phases, ses pièces, sa Timeline et les
  # décisions déjà prises sur les suggestions (#230). La Timeline et les décisions évitent les doublons : l'agent
  # ne repropose ni un élément déjà présent ni une suggestion refusée, et signale un élément que le mail modifie
  # par son identifiant (existing_id).
  class ProjectContextPayloadBuilder
    TIMELINE_LIMIT = 80
    DECISIONS_LIMIT = 40

    # thread_email_ids : les mails du fil lu ; leurs décisions passent avant celles du reste du projet
    def call(project, thread_email_ids: [])
      {
        id: project.id,
        title: project.title,
        # Phases déjà utilisées, que l'agent reprend pour ses propositions (#197)
        phases: project.phase_names,
        documents: project_documents(project),
        timeline: timeline(project),
        decisions: decisions(project, thread_email_ids)
      }
    end

    private

    def project_documents(project)
      project.documents.pieces.where.not(status: "rejected").order(received_at: :desc).limit(20).map do |document|
        {
          id: document.id,
          name: document.name,
          file_type: document.file_type,
          tag: document.tag,
          received_at: document.received_at&.iso8601,
          version_count: document.version_count
        }
      end
    end

    # Les tâches ouvertes d'abord, puis les éléments les plus récents
    def timeline(project)
      events = project.events.order(Arel.sql("CASE WHEN events.status = 'done' THEN 1 ELSE 0 END"),
                                    Arel.sql("COALESCE(events.ends_on, events.starts_on) DESC NULLS LAST"))
      events.limit(TIMELINE_LIMIT).map do |event|
        { id: event.id, kind: event.kind, title: event.title, starts_on: event.starts_on&.iso8601,
          ends_on: event.ends_on&.iso8601, status: event.status, phase: event.phase }
      end
    end

    def decisions(project, thread_email_ids)
      decided_suggestions(project, thread_email_ids).limit(DECISIONS_LIMIT).map do |suggestion|
        payload = suggestion.payload.to_h
        { kind: suggestion.kind, decision: suggestion.status,
          same_thread: thread_email_ids.include?(suggestion.email_id),
          title: payload["title"].presence || payload["filename"],
          date: payload.values_at("starts_at", "due_at").compact.first }
      end
    end

    # Celles du fil d'abord, les plus récentes ensuite
    def decided_suggestions(project, thread_email_ids)
      thread_first = ActiveRecord::Base.sanitize_sql_array(
        ["CASE WHEN suggestions.email_id IN (?) THEN 0 ELSE 1 END", thread_email_ids.presence || [0]]
      )
      project.suggestions.decided.where(kind: Suggestion::VIEWS.keys).order(Arel.sql(thread_first), updated_at: :desc)
    end
  end
end
