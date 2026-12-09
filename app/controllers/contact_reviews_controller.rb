# Accepter ou refuser un contact tiré des en-têtes d'un mail avant son entrée dans l'Annuaire (#172), depuis le
# Tableau de bord. Refuser garde la ligne : retrouvé par son adresse, le contact ne revient pas au mail suivant.
class ContactReviewsController < ApplicationController
  include ProjectScoped

  DECISIONS = %w[accepted rejected].freeze

  def update
    contact = @project.contacts.find(params[:contact_id])
    decision = params.require(:status)
    return head :unprocessable_content unless DECISIONS.include?(decision)

    contact.review!(decision)
    redirect_to project_path(@project), notice: notice(contact), status: :see_other
  end

  private

  def notice(contact)
    verb = contact.status == "accepted" ? "a été ajouté à l'Annuaire" : "a été refusé"
    "« #{contact.display_name} » #{verb}."
  end
end
