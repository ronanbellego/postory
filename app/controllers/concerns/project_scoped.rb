# Contrôleurs des vues d'un projet (Timeline, Bibliothèque, Annuaire…) :
# charge le projet et affiche le gabarit commun des vues d'un projet.
module ProjectScoped
  extend ActiveSupport::Concern

  included do
    # Une page chargée dans un Turbo Frame (la fenêtre d'ajout) n'a besoin que de son cadre
    layout -> { turbo_frame_request? ? "turbo_rails/frame" : "project" }
    before_action :set_project
  end

  private

  # Après un ajout depuis une fenêtre : la page ouverte se met à jour sur place, ce qui ferme la fenêtre.
  # request_id: nil, sinon Turbo ignore un rafraîchissement venu de sa propre requête. Sans Turbo, retour à la vue.
  def refresh_view(fallback_path)
    respond_to do |format|
      format.turbo_stream { render turbo_stream: turbo_stream.refresh(request_id: nil) }
      format.html { redirect_to fallback_path, status: :see_other }
    end
  end

  # Effacer des données (#165) est réservé au propriétaire du projet
  def require_owner!
    head :forbidden unless current_user.memberships.exists?(project: @project, role: "owner")
  end

  # Ne cherche le projet que parmi ceux de l'utilisateur connecté :
  # un identifiant d'un autre projet renvoie une erreur 404.
  def set_project
    @project = current_user.projects.find(params[:project_id])
  end
end
