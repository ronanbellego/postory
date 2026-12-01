# Timeline du projet : la frise (mails, événements et tâches) et les blocs « À faire » et « En attente ».
class EventsController < ApplicationController
  include ProjectScoped

  before_action :set_event, only: %i[update destroy]

  def index
    @timeline = Timeline.new(@project, today: Date.current)
    @task_board = TaskBoard.new(@project, today: Date.current)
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
end
