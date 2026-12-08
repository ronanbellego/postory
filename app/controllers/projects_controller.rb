# Accueil de l'application (la liste des projets), création d'un projet et Tableau de bord.
class ProjectsController < ApplicationController
  include HomeLoading

  layout :choose_layout

  def index
    load_home
  end

  # Tableau de bord du projet (#152)
  def show
    @project = current_user.projects.find(params[:id])
    @dashboard = Dashboard.new(@project, today: Date.current)
    if @dashboard.emails?
      @raw_data = RawData.new(@project, filter: params[:filter]) # tous les mails, sous les suggestions (#175)
    else
      @gmail_linked = gmail_linked?
    end
  end

  def new
    @project = Project.new
    @gmail_linked = gmail_linked?
    load_home unless turbo_frame_request?
  end

  # Le créateur devient propriétaire du projet, enregistré avec lui. Avec une boîte Gmail reliée, la fenêtre
  # « Libellés » s'enchaîne pour choisir les mails qui alimentent le projet (#16) ; sinon, son Tableau de bord.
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

  private

  def gmail_linked?
    current_user.mail_accounts.gmail.active.exists?
  end

  def redirect_after_create
    if gmail_linked?
      redirect_to edit_project_labels_path(@project, return_to: "dashboard"),
                  notice: "Le projet « #{@project.title} » est créé. Choisissez les libellés Gmail qui l'alimentent."
    else
      redirect_to project_path(@project), notice: "Le projet « #{@project.title} » est créé."
    end
  end

  # Le Tableau de bord prend le gabarit des vues d'un projet ; l'accueil et la création ont le leur.
  # Chargé dans la fenêtre (Turbo Frame « modal »), le formulaire n'a besoin que de son cadre.
  def choose_layout
    return "project" if action_name == "show"

    home_layout
  end

  def project_params
    params.expect(project: [:title])
  end
end
