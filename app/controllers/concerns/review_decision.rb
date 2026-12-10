# Accepter ou refuser une pièce jointe ou un contact avant son entrée dans une vue (#172) : la décision (status) et
# le retour, à la Timeline (return_to=timeline) ou à la fenêtre du mail d'où vient l'élément.
module ReviewDecision
  extend ActiveSupport::Concern

  DECISIONS = %w[accepted rejected].freeze

  private

  def decision
    params.require(:status).presence_in(DECISIONS)
  end

  def redirect_after_review(email, notice)
    destination = if params[:return_to] == "timeline" || email.nil?
                    project_events_path(@project)
                  else
                    project_email_path(@project, email)
                  end
    redirect_to destination, notice:, status: :see_other
  end
end
