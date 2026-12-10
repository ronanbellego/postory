module Ai
  # Éléments repérés par une lecture qui ne sont pas devenus des suggestions de cette lecture (#240), et pourquoi.
  # Quand l'agent relit une conversation, il ne repropose pas ce qu'il a déjà proposé ni ce qui est déjà dans la
  # Timeline (SuggestionBuilder, TimelineSuggestionGuard) ; la fenêtre du mail les montre pour qu'on les retrouve.
  # call rend une liste de KnownElement :
  # - suggestion : la suggestion faite par une autre lecture (même empreinte, ou intitulé semblable en attente ou
  #   refusé), avec son mail et son état ;
  # - event : l'élément de la Timeline auquel il correspond.
  class KnownElementsFinder
    KnownElement = Data.define(:kind, :title, :suggestion, :event)

    def initialize(analysis:, project:)
      @analysis = analysis
      @project = project
    end

    def call
      return [] unless @project && @analysis.result.is_a?(Hash)

      own = @analysis.suggestions.pluck(:fingerprint).to_set
      elements = items.filter_map do |item, kind|
        known(item, kind) unless own.include?(Suggestion.fingerprint_for(kind, item))
      end
      elements.uniq { |element| [element.suggestion&.id, element.event&.id] }
    end

    private

    def items
      SuggestionBuilder::MAPPINGS.flat_map do |field, kind|
        Array(@analysis.result[field]).grep(Hash).map { |item| [item, kind] }
      end
    end

    def known(item, kind)
      title = item["title"].presence || item["filename"].presence || item["label"].presence
      suggestion = earlier_suggestion(item, kind)
      suggestion, event = timeline_match(item, kind, title) if suggestion.nil? && timeline?(kind)
      KnownElement.new(kind:, title:, suggestion:, event:) if suggestion || event
    end

    # Pour un événement ou une tâche : une suggestion semblable en attente ou refusée, sinon l'élément de la Timeline
    def timeline_match(item, kind, title)
      similar = similar_suggestion(title)
      similar ? [similar, nil] : [nil, TimelineMatch.new(@project).call(item, kind)]
    end

    def earlier_suggestion(item, kind)
      others.where(fingerprint: Suggestion.fingerprint_for(kind, item)).first
    end

    def similar_suggestion(title)
      return if title.blank?

      others.where(kind: Event::KINDS, status: %w[pending rejected])
            .find { |other| Event.similar_titles?(other.payload.to_h["title"], title) }
    end

    def others
      @project.suggestions.where.not(email_analysis: @analysis).includes(:email).order(:created_at)
    end

    def timeline?(kind) = Suggestion::VIEWS[kind] == "timeline"
  end
end
