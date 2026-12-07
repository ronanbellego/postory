# « Retirer de ce projet » (#19) : écarte durablement un mail du projet, même si son libellé Gmail reste associé
# au projet ; la synchronisation ne l'y remet pas (EmailAttacher). Le rattachement garde sa ligne, avec la date
# du retrait (project_emails.removed_at). Les pièces et les contacts issus du mail restent dans le projet.
# « Remettre dans ce projet », depuis les données brutes, annule le retrait.
class EmailRemovalsController < ApplicationController
  include ProjectScoped

  before_action :set_link

  def create
    @link.update!(removed_at: Time.current) unless @link.removed_at
    redirect_back_or_to project_raw_emails_path(@project, filter: "removed"),
                        status: :see_other, notice: "« #{subject} » a été retiré de ce projet."
  end

  def destroy
    @link.update!(removed_at: nil)
    redirect_back_or_to project_raw_emails_path(@project),
                        status: :see_other, notice: "« #{subject} » est de nouveau dans ce projet."
  end

  private

  # Seul un mail rattaché au projet se retire : le mail source d'une pièce, sans rattachement, renvoie une 404
  def set_link
    @link = @project.project_emails.includes(:email).find_by!(email_id: params[:email_id])
  end

  def subject
    @link.email.subject.presence || "(Sans objet)"
  end
end
