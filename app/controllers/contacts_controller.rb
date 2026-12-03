# Annuaire du projet : la liste des contacts et de leurs organisations, et la fiche de chaque contact
# (ses mails, les pièces qu'il a envoyées, ses tâches). Le rôle et l'organisation d'un contact se
# modifient directement dans sa ligne.
class ContactsController < ApplicationController
  include ProjectScoped

  before_action :set_contact, only: %i[show update]

  def index
    @directory = Directory.new(@project)
    @web = ExchangeWeb.new(@project, emails: @directory.project_emails)
  end

  def show
    @emails = @contact.emails.to_a
    @pieces = @contact.sent_pieces
    @events = @contact.events.order(Arel.sql("COALESCE(ends_on, starts_on) ASC NULLS LAST"), :created_at).to_a
  end

  def update
    if @contact.update(contact_params)
      flash[:notice] = "« #{@contact.display_name} » a été mis à jour."
    else
      flash[:alert] = "« #{@contact.display_name} » n'a pas pu être mis à jour : " \
                      "#{@contact.errors.full_messages.to_sentence}."
    end
    respond_to do |format|
      # La page se met à jour sur place et la ligne repasse en lecture ; request_id: nil, sinon Turbo
      # ignore un rafraîchissement venu de sa propre requête
      format.turbo_stream { render turbo_stream: turbo_stream.refresh(request_id: nil) }
      format.html { redirect_to project_contacts_path(@project), status: :see_other }
    end
  end

  private

  def set_contact
    @contact = @project.contacts.find(params[:id])
  end

  def contact_params
    params.expect(contact: %i[role organization])
  end
end
