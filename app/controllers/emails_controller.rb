class EmailsController < ApplicationController
  include ProjectScoped

  def show
    @email = project_emails.find(params[:id])
    # Analyses faites dans le contexte de ce projet (ou avant #148, sans projet) : le résumé d'un autre projet
    # s'appuie sur des mails que ses membres ne voient pas forcément
    @analysis = @email.email_analyses.where(project: [@project, nil]).order(created_at: :desc).first
    # Historique des décisions (#175) : toutes les lectures du mail pour ce projet, la plus récente décision d'abord.
    # Une relecture du fil ne repropose pas une suggestion déjà traitée : elle n'est plus dans la dernière lecture.
    @decisions = @project.suggestions.decided.where(email: @email).order(updated_at: :desc, id: :desc)
    # Rattachement au projet (#19) : absent pour le mail source d'une pièce, qui n'est pas rattaché au projet
    @link = @project.project_emails.find_by(email: @email)
    # Projets de l'utilisateur auxquels le mail est rattaché ; ceux des autres utilisateurs ne sont pas cités
    @email_projects = current_user.projects.where(id: @email.project_emails.active.select(:project_id)).order(:title)
  end

  def analyze
    @email = project_emails.find(params[:id])
    request_analysis

    redirect_to project_email_path(@project, @email),
                notice: "L'analyse du mail a été mise en file d'attente."
  rescue Ai::AnalysisRequester::EnqueueError
    redirect_to project_email_path(@project, @email),
                alert: "Impossible de lancer l'analyse du mail."
  end

  private

  def request_analysis
    Ai::AnalysisRequester.new(
      email: @email,
      trigger_source: "manual",
      requested_by: current_user,
      project: @project
    ).call
  end

  def project_emails
    Email.where(id: @project.project_emails.select(:email_id))
         .or(Email.where(id: @project.documents.select(:email_id)))
  end
end
