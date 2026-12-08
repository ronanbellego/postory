# Bibliothèque du projet : recherche par nom et raccourcis par type de fichier ou par étiquette.
# Les filtres passent dans l’URL (?q=…&file_type=pdf&tag=…) : on peut la partager ou revenir en arrière.

class DocumentsController < ApplicationController
  include ProjectScoped

  def index
    @library = Library.new(@project, **library_params)
  end

  # Une pièce et ses versions, dans une fenêtre ouverte depuis une autre vue (fiche contact). Chaque version
  # s’ouvre ou se télécharge (DocumentFilesController) ; l’aperçu dans la fenêtre viendra avec #62.
  def show
    @piece = @project.documents.pieces
                     .includes(:email, file_attachment: :blob, versions: [:email, { file_attachment: :blob }])
                     .find(params[:id])
  end

  def analyze
    @piece = @project.documents.pieces.find(params[:id])
    version = @piece.current_version

    unless version.file.attached?
      redirect_to project_document_path(@project, @piece),
                  alert: "Aucun fichier disponible pour cette pièce."
      return
    end

    extension = File.extname(version.file.filename.to_s).downcase
    unless %w[.pdf .docx].include?(extension)
      redirect_to project_document_path(@project, @piece),
                  alert: "Ce format de document n'est pas encore pris en charge."
      return
    end

    analysis = version.document_analyses
                      .where(status: %w[queued running])
                      .latest_first
                      .first

    analysis ||= version.document_analyses.create!(
      requested_by: current_user,
      status: "queued"
    )

    if version.extraction_status == "completed" && version.extracted_text.present?
      AnalyzeDocumentJob.perform_later(analysis.id) if analysis.status == "queued"
      message = "L'analyse de la pièce a été mise en route."
    elsif version.extraction_status == "processing"
      message = "L'extraction du texte est déjà en cours. L'analyse suivra automatiquement."
    elsif version.extraction_status == "empty"
      analysis.update!(
        status: "failed",
        completed_at: Time.current,
        error_message: "Aucun texte exploitable n'a été extrait."
      )
      redirect_to project_document_path(@project, @piece),
                  alert: "Aucun texte exploitable n'a été trouvé dans ce document."
      return
    else
      ExtractDocumentTextJob.perform_later(version.id)
      message = "Extraction du texte en cours. L'analyse démarrera automatiquement ensuite."
    end

    redirect_to project_document_path(@project, @piece), notice: message
  end

  private

  def library_params
    filters = params.permit(:q, :group, :file_type, :tag)
    { query: filters[:q], group: filters[:group], file_type: filters[:file_type], tag: filters[:tag] }
  end
end
