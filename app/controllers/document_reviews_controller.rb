# Accepter ou refuser une pièce jointe avant son entrée dans la Bibliothèque (#172), sous son mail dans la Timeline
# ou dans la fenêtre du mail. Refuser garde la ligne : la pièce n'est ni dans la Bibliothèque ni dans la recherche,
# et ne revient pas au prochain import (même empreinte). Refuser n'enlève jamais une pièce déjà acceptée : on la
# supprime depuis la Bibliothèque.
class DocumentReviewsController < ApplicationController
  include ProjectScoped
  include ReviewDecision

  def update
    document = @project.documents.find(params[:document_id])
    return head :unprocessable_content unless decision

    document.review!(decision)
    redirect_after_review(document.email, notice(document))
  end

  private

  def notice(document)
    name = document.name.presence || "La pièce"
    document.accepted? ? "« #{name} » a été ajoutée à la Bibliothèque." : "« #{name} » a été refusée."
  end
end
