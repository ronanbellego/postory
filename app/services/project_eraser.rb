# Supprime un projet et ses données (#165) : ses mails passent par EmailEraser (un mail que garde un autre projet
# y reste), puis le projet part avec tout ce qui lui appartient (pièces et fichiers, tâches, contacts, libellés,
# invitations, accès des membres). Lancé par EraseProjectJob, une fois les accès retirés.
class ProjectEraser
  def initialize(project)
    @project = project
  end

  def call
    emails = Email.where(id: @project.project_emails.select(:email_id)).to_a
    EmailEraser.new(@project, emails).call
    @project.documents.order(:original_id).each(&:erase!)
    @project.reload.destroy!
  end
end
