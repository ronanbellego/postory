class ProjectsController < ApplicationController
  def index
    @projects = current_user.projects.order(updated_at: :desc)
  end

  # Tableau de bord du projet
  def show
    @project = current_user.projects.find(params[:id])
  end
end
