# Timeline du projet : mails, événements et tâches sur une même frise.
class EventsController < ApplicationController
  include ProjectScoped

  def index
    @timeline = Timeline.new(@project, today: Date.current)
  end
end
