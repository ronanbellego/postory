module Ai
  # Accepte une suggestion de l'agent et met à jour la vue qu'elle alimente (#40, #175) :
  # - un événement ou une tâche est ajouté à la Timeline (renvoie l'Event créé) ; une suggestion de mise à jour
  #   (event_id, #230) modifie l'élément existant. Création et modification sont notées dans son suivi ;
  # - une pièce citée classe la pièce jointe correspondante dans la Bibliothèque (renvoie le Document) : son
  #   étiquette, si elle n'en a pas et que le type donné par l'agent en contient une connue, et sa note, si elle
  #   n'en a pas. Rien de ce que l'utilisateur a saisi n'est écrasé ;
  # - une pièce citée sans pièce jointe, ou un montant, n'a rien à mettre à jour : l'acceptation est seulement
  #   enregistrée, et figure dans l'historique des décisions du mail (renvoie nil).
  #
  # « Modifier » (#40) passe les valeurs corrigées dans corrections : elles remplacent celles de l'agent
  # (title, starts_on, ends_on, contact_id, phase pour la Timeline ; tag, note pour une pièce). Ce qui diffère
  # de la proposition de l'agent est noté dans payload["corrections"], qui garde aussi la proposition d'origine.
  # Une valeur refusée par le modèle lève ActiveRecord::RecordInvalid sur l'élément corrigé, sans rien enregistrer.
  class SuggestionAcceptor
    class InvalidSuggestion < StandardError; end

    EVENT_FIELDS = %w[title starts_on ends_on contact_id phase].freeze
    DOCUMENT_FIELDS = %w[tag note].freeze

    def initialize(suggestion:, project:, corrections: {}, user: nil)
      @suggestion = suggestion
      @project = project
      @user = user
      @corrections = corrections.to_h.stringify_keys
    end

    def call
      @suggestion.with_lock do
        validate_suggestion!
        record, changes = apply
        payload = changes.present? ? @suggestion.payload.merge("corrections" => changes) : @suggestion.payload
        @suggestion.update!(status: "accepted", payload:)
        record
      end
    end

    private

    def validate_suggestion!
      unless @suggestion.project_id == @project.id
        raise InvalidSuggestion, "Cette suggestion n'appartient pas à ce projet."
      end

      raise InvalidSuggestion, "Cette suggestion n'est plus en attente." unless @suggestion.status == "pending"

      return if @suggestion.update?
      return unless @suggestion.kind == "task" && @suggestion.payload["status"] == "cancelled"

      raise InvalidSuggestion, "Une tâche annulée ne peut pas être ajoutée à la Timeline."
    end

    # [élément mis à jour, corrections retenues]
    def apply
      case @suggestion.kind
      when "event", "task" then save_corrected(draft_event, EVENT_FIELDS)
      when "document" then classify_document
      else [nil, {}]
      end
    end

    # Une pièce citée sans pièce jointe n'a rien à classer
    def classify_document
      return [nil, {}] unless @suggestion.document

      # Accepter la suggestion fait entrer la pièce jointe dans la Bibliothèque (#172)
      document = @suggestion.draft_document
      document.status = "accepted"
      save_corrected(document, DOCUMENT_FIELDS)
    end

    # Une date illisible de l'agent ne bloque pas une acceptation corrigée : le formulaire la laisse à remplir
    def draft_event
      @suggestion.draft_event(@project, strict: @corrections.empty?)
    rescue Suggestion::InvalidDate => e
      raise InvalidSuggestion, e.message
    end

    def save_corrected(record, fields)
      proposed = record.attributes.slice(*fields)
      record.assign_attributes(@corrections.slice(*fields).transform_values(&:presence))
      save(record)
      changes = record.attributes.slice(*fields).reject { |field, value| value == proposed[field] }
      [record, changes.transform_values(&:as_json)]
    end

    def save(record)
      return record.save! unless record.is_a?(Event)

      record.save_with_history!(by: @user, suggestion: @suggestion, email: @suggestion.email)
    end
  end
end
