# « Faire lire par l'agent » (#148) : lance la lecture de toutes les conversations à lire du projet, depuis la
# Timeline. La lecture se fait en arrière-plan, un fil à la fois (AnalyzeEmailJob) ; la Timeline montre sa progression.
class ProjectReadingsController < ApplicationController
  include ProjectScoped

  def create
    count = ProjectReading.new(@project).start!(trigger_source: "manual", requested_by: current_user)
    notice = if count.zero?
               "Toutes les conversations du projet sont déjà lues ou en cours de lecture."
             else
               "L'agent lit #{helpers.pluralize(count, 'conversation')} : ses suggestions arrivent au fur et à mesure."
             end
    redirect_to project_events_path(@project), notice:, status: :see_other
  end
end
