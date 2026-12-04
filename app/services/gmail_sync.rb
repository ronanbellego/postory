# Synchronise une boîte Gmail reliée (#7) : vérifie que Google lui donne toujours accès, importe les nouveaux mails
# de ses libellés associés à des projets, puis note la date de la synchronisation.
#
# L'import des fils (users.history.list depuis mail_accounts.sync_cursor, threads.get, messages.get au format raw)
# reste à écrire dans « import » (#7, critères 3 et 4). Pour chaque appel, passer par @connection.request : un jeton
# refusé y est renouvelé, un accès retiré y passe la boîte en « error ». Pour lire les mails, passer par
# EmailParser.each_valid : un mail mal formé est écarté sans interrompre les autres.
class GmailSync
  def initialize(account, connection: nil)
    @account = account
    @connection = connection || GmailConnection.new(account)
  end

  def call
    @connection.request { |service| service.get_user_profile("me") }
    import
    @account.update!(last_synced_at: Time.current)
  end

  private

  def import; end
end
