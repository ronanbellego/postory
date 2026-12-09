# Efface des mails d'un projet (#165), à la demande de l'utilisateur. Pour chaque mail :
# - tout ce qui le relie au projet part : ses pièces jointes (fichiers compris ; si une pièce a d'autres versions,
#   la suivante devient la pièce), les lectures de l'agent faites pour ce projet, leurs suggestions et les fils
#   lus. Les tâches et les événements restent : c'est le travail de l'utilisateur, ils perdent seulement leur lien
#   vers le mail. Le rattachement est gardé, marqué retiré (removed_at) : c'est lui qui empêche l'import Gmail de
#   rattacher de nouveau au projet un mail qu'un autre projet garde (EmailAttacher) ;
# - le mail lui-même n'est effacé pour de bon que si aucun autre projet ne le garde (rattachement en vigueur) :
#   son fichier .eml, ses identifiants Gmail et tout ce qui le concerne dans les projets qui l'avaient retiré.
#   L'empreinte de son Message-ID est notée (ErasedMessage) pour chaque utilisateur qui l'avait reçu (son premier
#   importateur et les propriétaires des boîtes qui l'ont lu), pour que l'import ne le ramène pas chez eux, et ses
#   extraits sont retirés des sources citées par l'assistant de recherche ;
# - enfin, les contacts du projet que plus aucun mail ne mentionne et qu'aucune tâche ne cite sont effacés.
#
#   EmailEraser.new(project, project.project_emails.map(&:email)).call  # => nombre de mails effacés pour de bon
#
# Long pour beaucoup de mails : passer par EraseEmailsJob.
class EmailEraser
  def initialize(project, emails)
    @project = project
    @emails = emails
  end

  def call
    @emails.count { |email| erase(email) }
  end

  private

  # true si le mail a été effacé pour de bon
  def erase(email)
    Email.transaction do
      addresses = email.addresses
      detach(email, @project)
      erased = !email.project_emails.active.exists?
      erase_everywhere(email) if erased
      @project.contacts.without_mail(addresses).each(&:destroy!)
      erased
    end
  end

  # Retire le mail du projet et tout ce qu'il y a apporté, sauf les tâches et les événements
  def detach(email, project)
    project.documents.where(email:).order(:original_id).each(&:erase!)
    project.email_analyses.where(email:).destroy_all
    project.suggestions.where(email:).destroy_all
    project.thread_readings.where(email:).destroy_all
    project.events.where(email:).update_all(email_id: nil)
    project.project_emails.where(email:, removed_at: nil).update_all(removed_at: Time.current)
  end

  # Plus aucun projet ne garde le mail : les projets qui l'avaient retiré le perdent aussi, puis le mail part
  def erase_everywhere(email)
    email.projects.each { |project| detach(email, project) }
    ErasedMessage.record(email.message_id, recipient_ids(email))
    SearchMessage.forget_source("email:#{email.id}")
    email.reload.destroy!
  end

  # Les utilisateurs qui avaient reçu le mail : celui qui l'a importé en premier, et ceux dont une boîte l'a lu
  def recipient_ids(email)
    email.mailbox_messages.joins(:mail_account).pluck("mail_accounts.user_id") | [email.user_id]
  end
end
