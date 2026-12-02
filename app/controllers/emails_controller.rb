# Un mail du projet, ouvert dans une fenêtre depuis la Bibliothèque (le mail source d'une pièce).
class EmailsController < ApplicationController
  include ProjectScoped

  def show
    @email = project_emails.find(params[:id])
  end

  private

  # Les mails rattachés au projet et les mails d'où viennent ses pièces : jamais ceux d'un autre projet
  def project_emails
    Email.where(id: @project.project_emails.select(:email_id))
         .or(Email.where(id: @project.documents.select(:email_id)))
  end
end
