# Lance la synchronisation de chaque boîte Gmail active (#7), à intervalle régulier (config/recurring.yml), sauf
# celles d'un compte en cours de suppression (#165).
# Une boîte = un job : une boîte en erreur, ou qui plante, ne retarde ni n'empêche la synchronisation des autres.
class GmailSyncAllJob < ApplicationJob
  queue_as :default

  def perform
    MailAccount.gmail.syncable.find_each { |account| GmailSyncJob.perform_later(account) }
  end
end
