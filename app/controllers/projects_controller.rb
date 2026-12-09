# Accueil de l'application (la liste des projets), création d'un projet et changement de son nom depuis
# l'accueil (#189, propriétaire seulement). Un projet s'ouvre sur sa Timeline.
class ProjectsController < ApplicationController
  include HomeLoading

  layout :choose_layout
  before_action :set_owned_project, only: %i[edit update]

  def index
    load_home
  end

  # Le Tableau de bord n'existe plus : un projet s'ouvre sur sa Timeline, où les suggestions de l'agent
  # s'affichent sous leur mail
  def show
    project = current_user.projects.find(params[:id])
    redirect_to project_events_path(project)
  end

  def new
    @project = Project.new
    @gmail_linked = gmail_linked?
    load_home unless turbo_frame_request?
  end

  # Le créateur devient propriétaire du projet, enregistré avec lui. Avec une boîte Gmail reliée, la fenêtre
  # « Libellés » s'enchaîne pour choisir les mails qui alimentent le projet (#16) ; sinon, sa Timeline.
  def create
    @project = Project.new(project_params)
    @project.memberships.build(user: current_user, role: "owner")
    if @project.save
      redirect_after_create
    else
      @gmail_linked = gmail_linked?
      load_home
      render :new, status: :unprocessable_content
    end
  end

  def edit
    load_home unless turbo_frame_request?
  end

  def update
    if @project.update(project_params)
      redirect_to root_path, notice: "Le projet s'appelle désormais « #{@project.title} »."
    else
      load_home
      render :edit, status: :unprocessable_content
    end
  end

  private

  # Seul le propriétaire d'un projet le renomme ; un membre invité reçoit une page introuvable
  def set_owned_project
    @project = current_user.projects.merge(Membership.where(role: "owner")).find(params[:id])
  end

  def gmail_linked?
    current_user.mail_accounts.gmail.active.exists?
  end

  def redirect_after_create
    if gmail_linked?
      redirect_to edit_project_labels_path(@project, return_to: "project"),
                  notice: "Le projet « #{@project.title} » est créé. Choisissez les libellés Gmail qui l'alimentent."
    else
      redirect_to project_events_path(@project), notice: "Le projet « #{@project.title} » est créé."
    end
  end

  # Chargé dans la fenêtre (Turbo Frame « modal »), le formulaire n'a besoin que de son cadre.
  def choose_layout
    home_layout
  end

  def project_params
    params.expect(project: [:title])
  end
end
