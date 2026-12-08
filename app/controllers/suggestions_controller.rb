class SuggestionsController < ApplicationController
  include ProjectScoped

  before_action :set_suggestion

  def accept
    Ai::SuggestionAcceptor.new(
      suggestion: @suggestion,
      project: @project
    ).call

    redirect_to_email(notice: "« #{helpers.suggestion_title(@suggestion)} » a été ajoutée à la Timeline.")
  rescue Ai::SuggestionAcceptor::InvalidSuggestion, ActiveRecord::RecordInvalid,
         KeyError => e
    redirect_to_email(alert: "Impossible d'accepter cette suggestion : #{e.message}")
  end

  def reject
    @suggestion.with_lock do
      unless @suggestion.status == "pending"
        raise Ai::SuggestionAcceptor::InvalidSuggestion,
              "Cette suggestion n'est plus en attente."
      end

      @suggestion.update!(status: "rejected")
    end

    redirect_to_email(notice: "La suggestion a été refusée.")
  rescue Ai::SuggestionAcceptor::InvalidSuggestion, ActiveRecord::RecordInvalid => e
    redirect_to_email(alert: "Impossible de refuser cette suggestion : #{e.message}")
  end

  private

  def set_suggestion
    @suggestion = @project.suggestions.find(params[:id])
  end

  # Retour à la fenêtre du mail ; à la Timeline, sous le mail, quand la suggestion y a été traitée
  def redirect_to_email(notice: nil, alert: nil)
    destination = if params[:return_to] == "timeline"
                    project_events_path(@project)
                  else
                    project_email_path(@project, @suggestion.email)
                  end
    redirect_to destination, notice: notice, alert: alert, status: :see_other
  end
end
