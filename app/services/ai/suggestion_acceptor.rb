module Ai
  class SuggestionAcceptor
    class InvalidSuggestion < StandardError; end

    def initialize(suggestion:, project:)
      @suggestion = suggestion
      @project = project
    end

    def call
      @suggestion.with_lock do
        validate_suggestion!
        event = create_event
        @suggestion.update!(status: "accepted")
        event
      end
    end

    private

    def validate_suggestion!
      unless @suggestion.project_id == @project.id
        raise InvalidSuggestion, "Cette suggestion n'appartient pas à ce projet."
      end

      raise InvalidSuggestion, "Cette suggestion n'est plus en attente." unless @suggestion.status == "pending"

      unless %w[event task].include?(@suggestion.kind)
        raise InvalidSuggestion, "Ce type de suggestion ne peut pas être ajouté à la Timeline."
      end

      return unless @suggestion.kind == "task" && @suggestion.payload["status"] == "cancelled"

      raise InvalidSuggestion, "Une tâche annulée ne peut pas être ajoutée à la Timeline."
    end

    def create_event
      attributes = {
        project: @project,
        email: @suggestion.email,
        kind: @suggestion.kind,
        title: suggestion_title,
        status: event_status
      }.merge(date_attributes)

      Event.create!(attributes)
    end

    def suggestion_title
      @suggestion.payload.fetch("title")
    end

    def event_status
      return unless @suggestion.kind == "task"

      @suggestion.payload["status"] == "completed" ? "done" : "open"
    end

    def date_attributes
      if @suggestion.kind == "event"
        {
          starts_on: parse_date("starts_at"),
          ends_on: parse_date("ends_at")
        }
      else
        { ends_on: parse_date("due_at") }
      end
    end

    def parse_date(field)
      value = @suggestion.payload[field]
      return if value.blank?

      date = Time.zone.parse(value)
      raise ArgumentError if date.nil?

      date.to_date
    rescue ArgumentError, TypeError
      raise InvalidSuggestion, "La date « #{value} » est invalide."
    end
  end
end
