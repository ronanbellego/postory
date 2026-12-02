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

  # Ne cherche le projet que parmi ceux de l'utilisateur connecté :
  # un identifiant d'un autre projet renvoie une erreur 404.
  def set_project
    @project = current_user.projects.find(params[:project_id])
  end
end
