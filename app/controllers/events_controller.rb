# Timeline du projet : la frise des mails, des événements et des tâches.
class EventsController < ApplicationController
  include ProjectScoped

  before_action :set_event, only: %i[show update destroy]

  def index
    @timeline = Timeline.new(@project, today: Date.current)
    @reading = ProjectReading.new(@project)
    @gmail_linked = current_user.mail_accounts.gmail.active.exists? if @timeline.empty?
  end

  # Détail d'une tâche ou d'un événement, dans une fenêtre ouverte depuis une autre vue (fiche contact)
  def show; end

  # Formulaire d'ajout d'une tâche, ouvert dans une fenêtre depuis le menu « + »
  def new
    @event = @project.events.new(kind: "task", status: "open")
  end

  def create
    @event = @project.events.new(task_params.merge(kind: "task", status: "open"))
    if @event.save
      flash[:notice] = "« #{@event.label} » a été ajoutée à la Timeline."
      respond_to do |format|
        # Depuis la fenêtre : la page ouverte se met à jour sur place, ce qui ferme la fenêtre.
        # request_id: nil, sinon Turbo ignore un rafraîchissement venu de sa propre requête.
        format.turbo_stream { render turbo_stream: turbo_stream.refresh(request_id: nil) }
        format.html { redirect_to project_events_path(@project), status: :see_other }
      end
    else
      render :new, status: :unprocessable_content
    end
  end

  # Cocher ou décocher une tâche (status), la reporter (ends_on)
  def update
    if @event.update(event_params)
      redirect_to project_events_path(@project), status: :see_other
    else
      redirect_to project_events_path(@project), status: :see_other,
                                                 alert: "« #{@event.label} » n'a pas pu être modifiée."
    end
  end

  def destroy
    @event.destroy
    redirect_to project_events_path(@project), status: :see_other, notice: "« #{@event.label} » a été supprimée."
  end

  private

  def set_event
    @event = @project.events.find(params[:id])
  end

  def event_params
    params.expect(event: %i[status ends_on])
  end

  def task_params
    params.expect(event: %i[title waiting starts_on ends_on contact_id phase])
  end
end
