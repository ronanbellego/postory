# Connexion d'une boîte Gmail par OAuth (#7). Ce n'est pas une connexion à l'application : Devise garde l'identifiant
# et le mot de passe ; OmniAuth sert seulement à autoriser la lecture de la boîte.
#
# Identifiant et secret du client OAuth de Google Cloud : dans .env en local, dans les variables de
# configuration de Heroku en production (jamais dans le dépôt). URL de retour à déclarer dans Google Cloud :
# http://localhost:3000/auth/google_oauth2/callback et son équivalent sur le domaine de production.
Rails.application.config.middleware.use OmniAuth::Builder do
  provider :google_oauth2, ENV.fetch("GOOGLE_CLIENT_ID", nil), ENV.fetch("GOOGLE_CLIENT_SECRET", nil),
           # gmail.readonly : lire les libellés et les mails, sans jamais envoyer, modifier ni supprimer
           scope: "email,https://www.googleapis.com/auth/gmail.readonly",
           # offline et consent : Google renvoie un jeton de rafraîchissement, même pour une boîte déjà reliée
           access_type: "offline", prompt: "consent", include_granted_scopes: true,
           # Pas de champs de profil inutiles : seule l'adresse de la boîte sert
           skip_image_info: true
end

# Le départ vers Google ne se fait qu'en POST, protégé par le jeton CSRF (omniauth-rails_csrf_protection)
OmniAuth.config.allowed_request_methods = %i[post]

# En développement, OmniAuth lève par défaut une exception au lieu de rediriger vers /auth/failure : un refus sur
# l'écran de Google afficherait une page d'erreur. On redirige partout, comme en production.
OmniAuth.config.on_failure = proc { |env| OmniAuth::FailureEndpoint.new(env).redirect_to_failure }
