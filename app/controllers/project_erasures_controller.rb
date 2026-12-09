# « Supprimer le projet » (#165) : une fenêtre qui dit ce qui sera effacé et demande d'écrire le nom du projet.
# À la confirmation, plus personne n'a accès au projet ; ses données sont effacées en arrière-plan
# (EraseProjectJob). Réservé au propriétaire du projet.
class ProjectErasuresController < ApplicationController
  include ProjectScoped

  before_action :require_owner!

  def new; end

  def create
    if params[:title].to_s.squish == @project.title.squish
      @project.memberships.delete_all
      @project.invitations.delete_all
      EraseProjectJob.perform_later(@project)
      redirect_to root_path, status: :see_other, notice: "Le projet « #{@project.title} » est en cours de suppression."
    else
      @error = "Écrivez exactement le nom du projet pour confirmer."
      render :new, status: :unprocessable_content
    end
  end
end
