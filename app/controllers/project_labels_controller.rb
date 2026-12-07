# Libellés Gmail d'un projet (#7), choisis dans une fenêtre par-dessus l'accueil : la liste est lue dans la
# boîte Gmail reliée de l'utilisateur, avec le nombre de fils de chaque libellé et les autres projets qui
# s'en servent. Un libellé ajouté lance l'import de ses fils en arrière-plan (#13, #17).
class ProjectLabelsController < ApplicationController
  include HomeLoading

  layout :home_layout

  before_action :set_project
  before_action :set_gmail_account
  before_action :set_return_path

  def edit
    load_home unless turbo_frame_request?
    load_labels if @gmail_account
  end

  def update
    return redirect_to edit_project_labels_path(@project, return_to: @return_to) unless @gmail_account

    # Seuls les libellés réellement présents dans la boîte sont retenus, avec le nom que Gmail leur donne
    chosen_ids = params.permit(label_ids: [])[:label_ids].to_a
    added = @project.choose_labels(@gmail_account, labels.select { |label| chosen_ids.include?(label.id) })
    added.each { |project_label| GmailLabelImportJob.perform_later(project_label) }
    notice = "Les libellés du projet « #{@project.title} » sont enregistrés."
    notice += " L'import de leurs mails a commencé : ils apparaîtront dans quelques instants." if added.any?
    redirect_to @return_path, notice:
  rescue GmailConnection::Error => e
    redirect_to edit_project_labels_path(@project, return_to: @return_to), alert: e.message
  end

  private

  def set_project
    @project = current_user.projects.find(params[:project_id])
  end

  def set_gmail_account
    @gmail_account = current_user.mail_accounts.gmail.active.first
  end

  # Ouverte juste après la création du projet (#16) ou depuis son Tableau de bord tant qu'il n'a pas de mail (#152),
  # la fenêtre ramène sur le Tableau de bord (?return_to=dashboard, comme les suggestions) ; ouverte depuis la carte
  # du projet, sur l'accueil
  def set_return_path
    @return_to = ("dashboard" if params[:return_to] == "dashboard")
    @return_path = @return_to ? project_path(@project) : root_path
  end

  def labels
    @labels ||= GmailLabelLister.new(@gmail_account).call
  end

  # Libellés de la boîte, ceux du projet, et pour chacun les autres projets qui s'en servent
  def load_labels
    @labels = labels
    @chosen_ids = @project.project_labels.where(mail_account: @gmail_account).pluck(:gmail_label_id)
    @other_projects = other_projects_by_label
  rescue GmailConnection::Unavailable => e
    @gmail_account = nil
    @unavailable = e.message
  rescue GmailConnection::Error => e # Google momentanément indisponible : la boîte reste reliée
    @labels = nil
    @unavailable = e.message
  end

  # Pour chaque libellé de la boîte, les titres des autres projets qui s'en servent
  def other_projects_by_label
    others = @gmail_account.project_labels.where.not(project: @project).includes(:project)
    others.group_by(&:gmail_label_id).transform_values { |links| links.map { |link| link.project.title } }
  end
end
