# Accepter ou refuser un contact tiré des en-têtes d'un mail avant son entrée dans l'Annuaire (#172), sous son
# mail dans la Timeline ou dans la fenêtre du mail. Refuser garde la ligne : retrouvé par son adresse, le contact
# ne revient pas au mail suivant.
class ContactReviewsController < ApplicationController
  include ProjectScoped
  include ReviewDecision

  def update
    contact = @project.contacts.find(params[:contact_id])
    return head :unprocessable_content unless decision

    contact.review!(decision)
    redirect_after_review(email_of(contact), notice(contact))
  end

  private

  def email_of(_contact)
    @project.emails.find_by(id: params[:email_id]) if params[:email_id].present?
  end

  def notice(contact)
    verb = contact.status == "accepted" ? "a été ajouté à l'Annuaire" : "a été refusé"
    "« #{contact.display_name} » #{verb}."
  end
end
