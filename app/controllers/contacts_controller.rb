# Annuaire du projet
class ContactsController < ApplicationController
  before_action :set_project

  def index
    @contacts = @project.contacts.order(:name)
  end

  private

  # Ne cherche le projet que parmi ceux de l'utilisateur connecté :
  # un identifiant d'un autre projet renvoie une erreur 404.
  def set_project
    @project = current_user.projects.find(params[:project_id])
  end
end
