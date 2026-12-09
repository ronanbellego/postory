# Effacer les mails choisis dans les Données brutes (#165). Les mails quittent le projet aussitôt ; l'effacement
# lui-même (pièces, lectures de l'agent, fichiers, contacts devenus sans mail) se fait en arrière-plan
# (EraseEmailsJob). Réservé au propriétaire du projet.
class EmailErasuresController < ApplicationController
  include ProjectScoped

  before_action :require_owner!

  def create
    links = @project.project_emails.where(email_id: Array(params[:email_ids]))
    email_ids = links.pluck(:email_id)
    if email_ids.empty?
      redirect_to raw_path, alert: "Choisissez au moins un mail à effacer.", status: :see_other
    else
      links.active.update_all(removed_at: Time.current)
      EraseEmailsJob.perform_later(@project, email_ids)
      count = helpers.pluralize(email_ids.size, "mail", plural: "mails")
      redirect_to raw_path, status: :see_other, notice: "#{count} en cours d'effacement."
    end
  end

  private

  def raw_path
    project_raw_emails_path(@project, filter: RawData::FILTERS.include?(params[:filter]) ? params[:filter] : nil)
  end
end
