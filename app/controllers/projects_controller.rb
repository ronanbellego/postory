class ProjectsController < ApplicationController
  # Le tableau de bord est une vue du projet : il prend le gabarit commun.
  layout "project", only: :show

  def index
    @projects = current_user.projects.order(updated_at: :desc)
  end

  # Tableau de bord du projet
  def show
    @project = current_user.projects.find(params[:id])
  end
end
