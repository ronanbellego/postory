# Lance la synchronisation de chaque boîte Gmail active (#7), à intervalle régulier (config/recurring.yml).
# Une boîte = un job : une boîte en erreur, ou qui plante, ne retarde ni n'empêche la synchronisation des autres.
class GmailSyncAllJob < ApplicationJob
  queue_as :default

  def perform
    MailAccount.gmail.active.find_each { |account| GmailSyncJob.perform_later(account) }
  end
end
