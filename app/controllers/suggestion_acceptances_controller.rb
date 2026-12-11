# « Tout accepter » (#41) : accepte d'un coup les suggestions à examiner d'un mail (email_id), ou de toute la
# Timeline sans email_id. Depuis la fenêtre du mail, avec ses pièces jointes à valider (#172) ; depuis la Timeline,
# qui ne les montre plus, sans elles (#257). Retour à la Timeline (return_to=timeline) ou à la fenêtre du mail.
class SuggestionAcceptancesController < ApplicationController
  include ProjectScoped

  def create
    suggestions = @project.suggestions_to_examine.order(:created_at, :id)
    suggestions = suggestions.where(email_id: params[:email_id]) if params[:email_id].present?
    result = Ai::SuggestionBatchAcceptor.new(project: @project, suggestions: suggestions.to_a,
                                             user: current_user).call
    email = @project.emails.find(params[:email_id]) if params[:email_id].present?
    reviewed = params[:return_to] == "timeline" ? 0 : PendingReviews.new(@project).accept!(email:)

    redirect_to destination, status: :see_other, notice: helpers.suggestion_batch_notice(result, reviewed:)
  end

  private

  def destination
    if params[:return_to] != "timeline" && params[:email_id].present?
      project_email_path(@project, @project.emails.find(params[:email_id]))
    else
      project_events_path(@project)
    end
  end
end
