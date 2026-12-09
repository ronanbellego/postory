# « Actualiser les mails » (#187), depuis le bouton « + » : lance tout de suite la synchronisation des boîtes
# Gmail de l'utilisateur dont un libellé alimente le projet, sans attendre la synchronisation automatique.
class ProjectSyncsController < ApplicationController
  include ProjectScoped

  # Des clics répétés n'empilent pas les synchronisations dans la file
  rate_limit to: 3, within: 1.minute, only: :create, with: lambda {
    redirect_to project_events_path(params[:project_id]), alert: MailAccountSyncsController::TOO_SOON
  }

  def create
    accounts = current_user.mail_accounts.gmail.active.where(id: @project.project_labels.select(:mail_account_id))
    if accounts.any?
      accounts.each { |account| GmailSyncJob.perform_later(account) }
      flash[:notice] = "Les mails du projet sont en cours d'actualisation : " \
                       "les nouveaux arrivent dans quelques instants."
    else
      flash[:alert] = "Aucune de vos boîtes Gmail n'alimente ce projet : choisissez d'abord ses libellés Gmail."
    end
    # Les nouveaux mails arrivent dans la Timeline
    redirect_to project_events_path(@project), status: :see_other
  end
end
