# Données de l'accueil, partagées par les contrôleurs dont les fenêtres s'ouvrent par-dessus
# (création d'un projet, connexion de Gmail)
module HomeLoading
  extend ActiveSupport::Concern

  private

  # Projets de l'accueil, les projets en cours d'abord, du plus récent au plus ancien, avec leurs données clés
  # (ProjectOverview) et ceux que l'utilisateur peut renommer (propriétaire), et la boîte Gmail reliée s'il y en
  # a une (active de préférence, sinon celle à relier, en erreur). Une boîte déliée par l'utilisateur
  # (« revoked », #164) ne compte pas : l'accueil propose de la connecter.
  def load_home
    @projects = current_user.projects.order(updated_at: :desc).partition { |project| !project.archived? }.flatten
    @overviews = ProjectOverview.for(@projects)
    @owned_project_ids = current_user.memberships.where(role: "owner").pluck(:project_id).to_set
    @gmail_account = current_user.mail_accounts.gmail.in_order_of(:status, %w[active error]).first
  end

  # L'accueil a son gabarit ; chargée dans la fenêtre (Turbo Frame « modal »), une page n'a besoin que de son cadre
  def home_layout
    turbo_frame_request? ? "turbo_rails/frame" : "home"
  end
end
