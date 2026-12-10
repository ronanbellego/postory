# Synchronise une boîte Gmail (#7) :
# - accès retiré : la boîte est déjà passée en « error » (GmailConnection), le job s'arrête sans nouvel essai ;
# - Google momentanément indisponible : nouvel essai, de plus en plus espacé, la boîte restant « active » ;
# - toute autre erreur fait échouer ce seul job (visible dans les jobs en échec de Solid Queue), la boîte
#   restant « active » : la synchronisation suivante réessaiera.
class GmailSyncJob < ApplicationJob
  queue_as :default

  # Une seule synchronisation à la fois par boîte, même si la précédente déborde sur l'intervalle suivant, et
  # jamais en même temps que l'import d'un libellé de la même boîte (même groupe que GmailLabelImportJob)
  limits_concurrency to: 1, key: :id.to_proc, group: "GmailAccount", duration: 15.minutes

  discard_on GmailConnection::Unavailable do |job, error|
    Rails.logger.warn("[GmailSyncJob] Boîte #{job.arguments.first&.id} en erreur : #{error.message}")
  end

  retry_on GmailConnection::Temporary, wait: :polynomially_longer, attempts: 5 do |job, error|
    Rails.logger.warn("[GmailSyncJob] Boîte #{job.arguments.first&.id} abandonnée après 5 essais : #{error.message}")
  end

  # Une boîte supprimée (ou déliée) entre la mise en file et l'exécution n'est simplement plus synchronisée
  discard_on ActiveJob::DeserializationError

  def perform(account)
    return unless account.syncable? # boîte en erreur, ou compte en cours de suppression (#165)

    GmailSync.new(account).call
  end
end
