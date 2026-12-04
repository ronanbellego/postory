# « Synchroniser maintenant » (#56) : lance la synchronisation d'une boîte Gmail de l'utilisateur en arrière-plan,
# sans attendre les 10 minutes de la synchronisation automatique. La fenêtre « Boîte Gmail » se rouvre avec un
# message ; la date de la dernière synchronisation change quand le job a fini.
class MailAccountSyncsController < ApplicationController
  # Des clics répétés n'empilent pas les synchronisations dans la file
  TOO_SOON = "Une synchronisation vient d'être lancée : patientez un instant.".freeze
  rate_limit to: 3, within: 1.minute, only: :create, with: -> { redirect_to mail_accounts_path, alert: TOO_SOON }

  def create
    account = current_user.mail_accounts.gmail.find(params[:mail_account_id])
    if account.status == "active"
      GmailSyncJob.perform_later(account)
      redirect_to mail_accounts_path, notice: "La synchronisation de #{account.address} est lancée : les nouveaux " \
                                              "mails arrivent dans quelques instants. Rouvrez cette fenêtre pour " \
                                              "voir la date de synchronisation à jour."
    else
      redirect_to mail_accounts_path, alert: "Reliez de nouveau #{account.address} avant de la synchroniser."
    end
  end
end
