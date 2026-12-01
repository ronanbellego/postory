# Timeline du projet
class EventsController < ApplicationController
  include ProjectScoped

  def index
    @events = @project.events.order(:starts_on)
  end
end
