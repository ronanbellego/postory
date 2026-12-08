# Extrait le texte d'une version de pièce (#173), puis lance les analyses qui l'attendaient ; si l'extraction
# échoue ou ne donne rien, ces analyses passent en échec avec la raison.
class ExtractDocumentTextJob < ApplicationJob
  queue_as :default

  # Erreurs prévues : statut, message enregistré et message des analyses en attente
  KNOWN_FAILURES = {
    DocumentTextExtractor::UnsupportedFormat => ["unsupported", "Format non pris en charge"],
    DocumentTextExtractor::FileTooLarge => ["failed", "Fichier trop volumineux pour l'extraction"]
  }.freeze

  def perform(document_id)
    document = Document.find(document_id)
    return unless claim(document)

    store(document, DocumentTextExtractor.new(document).call)
  rescue *KNOWN_FAILURES.keys => e
    fail_extraction(document, *KNOWN_FAILURES.fetch(e.class))
  rescue StandardError => e
    Rails.logger.error("[ExtractDocumentTextJob] Document #{document_id}: #{e.class}")
    fail_extraction(document, "failed", "L'extraction du texte a échoué")
    raise
  end

  private

  # Passe le document en « processing », sauf si le texte est déjà extrait ou en cours d'extraction
  def claim(document)
    document.with_lock do
      already_done = document.extraction_status == "completed" && document.extracted_text.present?
      next false if already_done || document.extraction_status == "processing"

      document.update!(extraction_status: "processing", extraction_error: nil)
    end
  end

  def store(document, text)
    document.update!(extracted_text: text, extraction_status: text.present? ? "completed" : "empty",
                     extraction_error: nil, extracted_at: Time.current)
    return fail_queued_analyses(document, DocumentAnalysisRequester::NO_TEXT) if text.blank?

    document.document_analyses.where(status: "queued").find_each do |analysis|
      AnalyzeDocumentJob.perform_later(analysis.id)
    end
  end

  def fail_extraction(document, status, message)
    return unless document

    document.update!(extraction_status: status, extraction_error: message, extracted_at: Time.current)
    fail_queued_analyses(document, "#{message}.")
  end

  def fail_queued_analyses(document, message)
    document.document_analyses.where(status: "queued").find_each do |analysis|
      analysis.update!(status: "failed", completed_at: Time.current, error_message: message)
    end
  end
end
