# Timeline du projet
class EventsController < ApplicationController
  before_action :set_project

  def index
    @events = @project.events.order(:starts_on)
  end

  private

  # Ne cherche le projet que parmi ceux de l'utilisateur connecté :
  # un identifiant d'un autre projet renvoie une erreur 404.
  def set_project
    @project = current_user.projects.find(params[:project_id])
  end
end
