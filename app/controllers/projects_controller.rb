# Accueil de l'application (la liste des projets), création d'un projet et Tableau de bord.
class ProjectsController < ApplicationController
  layout :choose_layout

  def index
    load_home
  end

  # Tableau de bord du projet
  def show
    @project = current_user.projects.find(params[:id])
  end

  def new
    @project = Project.new
    load_home unless turbo_frame_request?
  end

  # Le créateur devient propriétaire du projet, enregistré avec lui
  def create
    @project = Project.new(project_params)
    @project.memberships.build(user: current_user, role: "owner")
    if @project.save
      redirect_to project_path(@project), notice: "Le projet « #{@project.title} » est créé."
    else
      load_home
      render :new, status: :unprocessable_content
    end
  end

  private

  # Projets de l'accueil, du plus récent au plus ancien, avec leurs membres et la date de leur dernier mail
  def load_home
    @projects = current_user.projects.includes(memberships: :user).order(updated_at: :desc)
    @last_mail_dates = Project.last_mail_dates(@projects)
  end

  # Le Tableau de bord prend le gabarit des vues d'un projet ; l'accueil et la création ont le leur.
  # Chargé dans la fenêtre (Turbo Frame « modal »), le formulaire n'a besoin que de son cadre.
  def choose_layout
    return "project" if action_name == "show"

    turbo_frame_request? ? "turbo_rails/frame" : "home"
  end

  def project_params
    params.expect(project: [:title])
  end
end
