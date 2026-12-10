require "digest"
require "json"

module Ai
  class SuggestionBuilder
    # Synthèse, événements, tâches et pièces seulement (#230)
    MAPPINGS = {
      "events" => "event",
      "tasks" => "task",
      "documents" => "document"
    }.freeze

    def initialize(analysis:)
      @analysis = analysis
      @email = analysis.email
    end

    def call
      project = @analysis.project || unique_project

      @analysis.with_lock do
        @timeline_guard = TimelineSuggestionGuard.new(project:, analysis: @analysis)
        MAPPINGS.each do |field, kind|
          Array(@analysis.result[field]).each do |item|
            create_suggestion(item, kind, project)
          end
        end
      end
    end

    private

    def unique_project
      projects = @email.projects.to_a + attached_documents.map(&:project)
      projects.uniq(&:id).one? ? projects.uniq(&:id).first : nil
    end

    def attached_documents
      @attached_documents ||= @email.documents.includes(:project).to_a
    end

    # Une proposition déjà faite au projet, par une lecture précédente du fil, n'est pas recréée : une tâche
    # acceptée ou refusée ne revient pas en attente (#148)
    #
    # Un événement ou une tâche passe en plus par TimelineSuggestionGuard (#230) : pas de doublon, et une mise à
    # jour plutôt qu'un ajout quand il est déjà dans la Timeline.
    def create_suggestion(item, kind, project)
      attributes = suggestion_attributes(item, kind, project)
      return if already_proposed?(project, attributes.fetch(:fingerprint))

      attributes = @timeline_guard.call(item, attributes) if Suggestion::VIEWS[kind] == "timeline"
      return unless attributes

      Suggestion.find_or_create_by!(
        email_analysis: @analysis,
        fingerprint: attributes.fetch(:fingerprint)
      ) do |suggestion|
        suggestion.assign_attributes(attributes)
      end
    end

    def suggestion_attributes(item, kind, project)
      base_attributes(item, kind, project)
        .merge(evidence_attributes(item))
        .merge(source_attributes(item))
        .merge(model_attributes)
    end

    def base_attributes(item, kind, project)
      {
        email: @email,
        project: project,
        document: matching_document(item, project),
        kind: kind,
        status: "pending",
        payload: item,
        confidence: item["confidence"],
        fingerprint: fingerprint(kind, item)
      }
    end

    def matching_document(item, project)
      return unless project
      return unless item["filename"].present?

      matches = attached_documents.select do |document|
        document.project_id == project.id &&
          document.name.to_s.casecmp?(item["filename"].to_s)
      end

      matches.one? ? matches.first : nil
    end

    def evidence_attributes(item)
      { evidence: { excerpt: item["evidence"] } }
    end

    def source_attributes(item)
      {
        source_type: source_type(item["source"]),
        source_reference: {
          source: item["source"],
          reference: item["source_reference"]
        }
      }
    end

    def model_attributes
      {
        provider: @analysis.provider,
        model: @analysis.model,
        prompt_version: @analysis.prompt_version
      }
    end

    def source_type(source)
      value = source.to_s.downcase

      return "metadata" if value.include?("metadata")
      return "attachment" if value.include?("attachment") || value.include?("document")
      return "body" if value.include?("body") || value.include?("email")

      "combined"
    end

    def already_proposed?(project, fingerprint)
      return false unless project

      project.suggestions.where(fingerprint:).where.not(email_analysis: @analysis).exists?
    end

    def fingerprint(kind, item) = Suggestion.fingerprint_for(kind, item)
  end
end
