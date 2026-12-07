class ExtractDocumentTextJob < ApplicationJob
  queue_as :default

  def perform(document_id)
    document = Document.find(document_id)

    should_extract = document.with_lock do
      if document.extraction_status == "completed" &&
         document.extracted_text.present?
        false
      elsif document.extraction_status == "processing"
        false
      else
        document.update!(
          extraction_status: "processing",
          extraction_error: nil
        )
        true
      end
    end

    return unless should_extract

    text = DocumentTextExtractor.new(document).call

    document.update!(
      extracted_text: text,
      extraction_status: text.present? ? "completed" : "empty",
      extraction_error: nil,
      extracted_at: Time.current
    )

    if text.present?
      document.document_analyses.where(status: "queued").find_each do |analysis|
        AnalyzeDocumentJob.perform_later(analysis.id)
      end
    else
      fail_queued_analyses(document, "Aucun texte exploitable n'a été extrait.")
    end
  rescue DocumentTextExtractor::UnsupportedFormat
    document&.update!(
      extraction_status: "unsupported",
      extraction_error: "Format non pris en charge",
      extracted_at: Time.current
    )
    fail_queued_analyses(document, "Format non pris en charge.")
  rescue DocumentTextExtractor::FileTooLarge
    document&.update!(
      extraction_status: "failed",
      extraction_error: "Fichier trop volumineux pour l'extraction",
      extracted_at: Time.current
    )
    fail_queued_analyses(document, "Fichier trop volumineux pour l'extraction.")
  rescue StandardError => error
    Rails.logger.error(
      "[ExtractDocumentTextJob] Document #{document_id}: #{error.class}"
    )

    document&.update!(
      extraction_status: "failed",
      extraction_error: "L'extraction du texte a échoué",
      extracted_at: Time.current
    )
    fail_queued_analyses(document, "L'extraction du texte a échoué.")

    raise
  end

  private

  def fail_queued_analyses(document, message)
    return unless document

    document.document_analyses.where(status: "queued").find_each do |analysis|
      analysis.update!(
        status: "failed",
        completed_at: Time.current,
        error_message: message
      )
    end
  end
end
