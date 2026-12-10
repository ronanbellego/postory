class SuggestionsController < ApplicationController
  include ProjectScoped

  before_action :set_suggestion
  before_action :require_editable, only: %i[edit update]

  # « Modifier » (#40) : le formulaire prérempli par ce que l'agent a lu, dans une fenêtre
  def edit
    @record = draft_record
  end

  # Accepte la suggestion avec les valeurs corrigées. Depuis la Timeline, la vue se rafraîchit ; depuis la
  # fenêtre du mail, on y revient.
  def update
    Ai::SuggestionAcceptor.new(suggestion: @suggestion, project: @project, corrections: correction_params,
                               user: current_user).call
    flash[:notice] = helpers.suggestion_accepted_notice(@suggestion)
    after_correction
  rescue ActiveRecord::RecordInvalid => e
    raise if e.record == @suggestion

    @record = e.record
    render :edit, status: :unprocessable_content
  rescue Ai::SuggestionAcceptor::InvalidSuggestion => e
    redirect_to_email(alert: "Impossible d'accepter cette suggestion : #{e.message}")
  end

  def accept
    Ai::SuggestionAcceptor.new(
      suggestion: @suggestion,
      project: @project,
      user: current_user
    ).call

    redirect_to_email(notice: helpers.suggestion_accepted_notice(@suggestion))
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

  def after_correction
    if params[:return_to] == "timeline"
      refresh_view(project_events_path(@project))
    else
      redirect_to project_email_path(@project, @suggestion.email), status: :see_other
    end
  end

  def require_editable
    return if @suggestion.editable?

    redirect_to_email(alert: "Cette suggestion ne peut plus être modifiée.")
  end

  def draft_record
    @suggestion.view == "timeline" ? @suggestion.draft_event(@project, strict: false) : @suggestion.draft_document
  end

  def correction_params
    if @suggestion.view == "timeline"
      params.expect(event: Ai::SuggestionAcceptor::EVENT_FIELDS)
    else
      params.expect(document: Ai::SuggestionAcceptor::DOCUMENT_FIELDS)
    end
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
