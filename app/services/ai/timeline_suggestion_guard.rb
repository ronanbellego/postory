module Ai
  # Garde-fou contre les doublons de la Timeline (#230), pour un événement ou une tâche lu par l'agent. call rend
  # les attributs de la suggestion à créer, ou nil quand il ne faut rien proposer :
  # - le même élément vient déjà d'être proposé dans cette lecture (un événement et une tâche au même intitulé) ;
  # - une suggestion semblable attend une décision, ou a été refusée ;
  # - l'élément est déjà dans la Timeline (TimelineMatch) et le mail n'y change rien.
  # Quand le mail le modifie, la suggestion devient une mise à jour : event_id et payload["changes"].
  class TimelineSuggestionGuard
    def initialize(project:, analysis:)
      @project = project
      @analysis = analysis
      @seen_titles = []
    end

    def call(item, attributes)
      title = item["title"]
      return if duplicate_title?(title) || similar_suggestion?(title)

      target = TimelineMatch.new(@project).call(item, attributes[:kind])
      return attributes unless target

      changes = TimelineMatch.changes(target, item, target.kind)
      return if changes.empty?

      attributes.merge(event: target, kind: target.kind, payload: item.merge("changes" => changes))
    end

    private

    def duplicate_title?(title)
      return true if @seen_titles.any? { |seen| Event.similar_titles?(seen, title) }

      @seen_titles << title
      false
    end

    def similar_suggestion?(title)
      return false unless @project

      @project.suggestions.where(kind: Event::KINDS, status: %w[pending rejected])
              .where.not(email_analysis: @analysis)
              .pluck(Arel.sql("payload->>'title'"))
              .any? { |other| Event.similar_titles?(other, title) }
    end
  end
end
