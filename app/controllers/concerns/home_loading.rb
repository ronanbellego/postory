# Données de l'accueil, partagées par les contrôleurs dont les fenêtres s'ouvrent par-dessus
# (création d'un projet, connexion de Gmail)
module HomeLoading
  extend ActiveSupport::Concern

  private

  # Projets de l'accueil, du plus récent au plus ancien, avec leurs membres et la date de leur dernier mail,
  # et la boîte Gmail reliée s'il y en a une (active de préférence, sinon celle à relier, en erreur). Une boîte
  # déliée par l'utilisateur (« revoked », #164) ne compte pas : l'accueil propose de connecter Gmail.
  def load_home
    @projects = current_user.projects.includes(:project_labels, memberships: :user).order(updated_at: :desc)
    @last_mail_dates = Project.last_mail_dates(@projects)
    @gmail_account = current_user.mail_accounts.gmail.in_order_of(:status, %w[active error]).first
  end

  # L'accueil a son gabarit ; chargée dans la fenêtre (Turbo Frame « modal »), une page n'a besoin que de son cadre
  def home_layout
    turbo_frame_request? ? "turbo_rails/frame" : "home"
  end
end
