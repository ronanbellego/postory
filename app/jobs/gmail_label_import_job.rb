# Import en arrière-plan des fils d'un libellé Gmail associé à un projet (#13), lancé quand le libellé est
# choisi. Un libellé retiré entre-temps n'importe plus rien ; une boîte dont l'accès a été retiré est passée
# en « error » par GmailConnection, sans relancer le job.
class GmailLabelImportJob < ApplicationJob
  queue_as :default

  discard_on ActiveRecord::RecordNotFound, ActiveJob::DeserializationError, GmailConnection::Unavailable

  def perform(project_label)
    GmailLabelImporter.new(project_label).call
  end
end
