module Ai
  class ProjectContextPayloadBuilder
    def call(project)
      {
        id: project.id,
        title: project.title,
        # Phases déjà utilisées, que l'agent reprend pour ses propositions (#197)
        phases: project.phase_names,
        documents: project_documents(project)
      }
    end

    private

    def project_documents(project)
      project.documents.pieces.order(received_at: :desc).limit(20).map do |document|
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
  end
end
