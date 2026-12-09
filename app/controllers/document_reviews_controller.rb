# Accepter ou refuser une pièce jointe avant son entrée dans la Bibliothèque (#172), depuis le Tableau de bord ou
# la fenêtre du mail. Refuser garde la ligne : la pièce n'est ni dans la Bibliothèque ni dans la recherche, et ne
# revient pas au prochain import (même empreinte).
class DocumentReviewsController < ApplicationController
  include ProjectScoped

  DECISIONS = %w[accepted rejected].freeze

  def update
    document = @project.documents.find(params[:document_id])
    decision = params.require(:status)
    return head :unprocessable_content unless DECISIONS.include?(decision)

    document.update!(status: decision)
    redirect_to destination(document), notice: notice(document), status: :see_other
  end

  private

  # Retour au Tableau de bord, ou à la fenêtre du mail d'où vient la pièce
  def destination(document)
    return project_path(@project) if params[:return_to] == "dashboard" || document.email_id.nil?

    project_email_path(@project, document.email_id)
  end

  def notice(document)
    name = document.name.presence || "La pièce"
    document.accepted? ? "« #{name} » a été ajoutée à la Bibliothèque." : "« #{name} » a été refusée."
  end
end
