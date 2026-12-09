module Ai
  # Accepte une suggestion de l'agent et met à jour la vue qu'elle alimente (#40, #175) :
  # - un événement ou une tâche est ajouté à la Timeline (renvoie l'Event créé) ;
  # - une pièce citée fait entrer la pièce jointe correspondante dans la Bibliothèque (#172) et la classe (renvoie
  #   le Document) : son étiquette, si elle n'en a pas et que le type donné par l'agent en contient une connue, et
  #   sa note, si elle n'en a pas. Rien de ce que l'utilisateur a saisi n'est écrasé ;
  # - une pièce citée sans pièce jointe, ou un montant, n'a rien à mettre à jour : l'acceptation est seulement
  #   enregistrée, et figure dans l'historique des décisions du mail (renvoie nil).
  class SuggestionAcceptor
    class InvalidSuggestion < StandardError; end

    def initialize(suggestion:, project:)
      @suggestion = suggestion
      @project = project
    end

    def call
      @suggestion.with_lock do
        validate_suggestion!
        record = apply
        @suggestion.update!(status: "accepted")
        record
      end
    end

    private

    def validate_suggestion!
      unless @suggestion.project_id == @project.id
        raise InvalidSuggestion, "Cette suggestion n'appartient pas à ce projet."
      end

      raise InvalidSuggestion, "Cette suggestion n'est plus en attente." unless @suggestion.status == "pending"

      return unless @suggestion.kind == "task" && @suggestion.payload["status"] == "cancelled"

      raise InvalidSuggestion, "Une tâche annulée ne peut pas être ajoutée à la Timeline."
    end

    def apply
      case @suggestion.kind
      when "event", "task" then create_event
      when "document" then classify_document
      end
    end

    def classify_document
      document = @suggestion.document
      return unless document

      document.tag = Document.known_tag(@suggestion.payload["document_type"]) if document.tag.blank?
      document.note = @suggestion.payload["description"] if document.note.blank?
      document.status = "accepted"
      document.save!
      document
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
