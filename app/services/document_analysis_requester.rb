# Demande l'analyse de la version en vigueur d'une pièce (#173) : réutilise une analyse déjà en file ou en cours,
# puis lance l'analyse si le texte est extrait, ou l'extraction, que l'analyse suivra.
#
#   DocumentAnalysisRequester.new(piece, requested_by: user).call   # => [:notice, "…"] ou [:alert, "…"]
class DocumentAnalysisRequester
  SUPPORTED_EXTENSIONS = %w[.pdf .docx].freeze
  NO_TEXT = "Aucun texte exploitable n'a été extrait.".freeze

  def initialize(piece, requested_by:)
    @version = piece.current_version
    @requested_by = requested_by
  end

  def call
    return [:alert, "Aucun fichier disponible pour cette pièce."] unless @version.file.attached?
    return [:alert, "Ce format de document n'est pas encore pris en charge."] unless supported?

    request(analysis)
  end

  private

  def supported?
    SUPPORTED_EXTENSIONS.include?(File.extname(@version.file.filename.to_s).downcase)
  end

  def analysis
    @version.document_analyses.where(status: %w[queued running]).latest_first.first ||
      @version.document_analyses.create!(requested_by: @requested_by, status: "queued")
  end

  def request(analysis)
    case @version.extraction_status
    when "completed" then analyze(analysis)
    when "processing" then [:notice, "L'extraction du texte est déjà en cours. L'analyse suivra automatiquement."]
    when "empty" then fail_without_text(analysis)
    else extract
    end
  end

  # Texte marqué extrait mais vide : on l'extrait de nouveau, comme avant
  def analyze(analysis)
    return extract if @version.extracted_text.blank?

    AnalyzeDocumentJob.perform_later(analysis.id) if analysis.status == "queued"
    [:notice, "L'analyse de la pièce a été mise en route."]
  end

  def fail_without_text(analysis)
    analysis.update!(status: "failed", completed_at: Time.current, error_message: NO_TEXT)
    [:alert, "Aucun texte exploitable n'a été trouvé dans ce document."]
  end

  def extract
    ExtractDocumentTextJob.perform_later(@version.id)
    [:notice, "Extraction du texte en cours. L'analyse démarrera automatiquement ensuite."]
  end
end
