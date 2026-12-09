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

  # Formulaire d'ajout d'une tâche (?kind=task, par défaut) ou d'un événement (?kind=event), ouvert dans une
  # fenêtre depuis le bouton « + »
  def new
    @event = @project.events.new(kind: new_kind, status: (new_kind == "task" ? "open" : nil))
  end

  def create
    @event = @project.events.new(new_event_attributes)
    if @event.save
      flash[:notice] = "« #{@event.label} » a été ajoutée à la Timeline."
      refresh_view(project_events_path(@project))
    else
      render :new, status: :unprocessable_content
    end
  end

  # Cocher ou décocher une tâche (status), la reporter (ends_on), ou « Modifier » sur place : intitulé, dates,
  # interlocuteur et phase (waiting garde le préfixe d'une attente)
  def update
    label = @event.label
    if @event.update(event_params)
      notice = "« #{@event.label} » a été modifiée." if event_params.key?(:title)
      redirect_to project_events_path(@project), status: :see_other, notice:
    else
      redirect_to project_events_path(@project), status: :see_other,
                                                 alert: "« #{label} » n'a pas pu être modifiée : " \
                                                        "#{@event.errors.full_messages.to_sentence}."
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
    params.expect(event: %i[status title waiting starts_on ends_on contact_id phase])
  end

  def new_kind
    params[:kind] == "event" ? "event" : "task"
  end

  # Une tâche (par défaut) s'ouvre ; un événement n'a pas de statut
  def new_event_attributes
    if params.dig(:event, :kind) == "event"
      event_form_params.merge(kind: "event")
    else
      task_params.merge(kind: "task", status: "open")
    end
  end

  def event_form_params
    params.expect(event: %i[title starts_on ends_on contact_id phase])
  end

  def task_params
    params.expect(event: %i[title waiting starts_on ends_on contact_id phase])
  end
end
