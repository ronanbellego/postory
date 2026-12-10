# « Lire le mail » (#226), sur sa ligne de la vue Tableau : l'agent lit la conversation du mail (ProjectReading),
# puis le tableau se recharge sur place, la ligne indiquant « Lecture en cours ».
class EmailReadingsController < ApplicationController
  include ProjectScoped

  def create
    email = @project.emails.find(params[:email_id])
    ProjectReading.new(@project).start_thread!(email, trigger_source: "manual", requested_by: current_user)

    redirect_to project_raw_emails_path(@project, filter: params[:filter].presence), status: :see_other
  end
end
