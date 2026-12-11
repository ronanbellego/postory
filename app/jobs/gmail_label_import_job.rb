# Import en arrière-plan des fils d'un libellé Gmail associé à un projet (#13), lancé quand le libellé est
# choisi :
# - accès retiré : la boîte est déjà passée en « error » (GmailConnection), le job s'arrête sans nouvel essai ;
# - Google momentanément indisponible : nouvel essai, de plus en plus espacé. Comme les mails déjà importés ne
#   sont ni relus ni rattachés deux fois, l'import reprend là où il s'était arrêté ;
# - un libellé retiré ou une boîte supprimée entre-temps : rien à importer.
class GmailLabelImportJob < ApplicationJob
  queue_as :default

  # Un seul import ou une seule synchronisation à la fois par boîte (même groupe que GmailSyncJob)
  limits_concurrency to: 1, key: :mail_account_id.to_proc, group: "GmailAccount",
                     duration: 30.minutes

  discard_on GmailConnection::Unavailable do |job, error|
    Rails.logger.warn("[GmailLabelImportJob] Libellé #{job.arguments.first&.id} : #{error.message}")
  end

  retry_on GmailConnection::Temporary, wait: :polynomially_longer, attempts: 5 do |job, error|
    Rails.logger.warn("[GmailLabelImportJob] Libellé #{job.arguments.first&.id} abandonné après 5 essais : " \
                      "#{error.message}")
  end

  discard_on ActiveRecord::RecordNotFound, ActiveJob::DeserializationError

  def perform(project_label)
    return unless project_label.mail_account.syncable? # boîte en erreur, ou compte en cours de suppression (#165)

    # Les pages ouvertes des projets de la boîte montrent les mails au fur et à mesure (#258) : un fil se rattache à
    # chaque projet dont un libellé y figure
    notifier = ImportedMailsNotifier.new(project_label.mail_account.project_labels.includes(:project).map(&:project))
    GmailLabelImporter.new(project_label).call { |attached| notifier.call(attached) }
    notifier.finish
  end
end
