Rails.application.routes.draw do
  devise_for :users, controllers: {
    confirmations: "users/confirmations"
  }

  # Accueil : les projets de l'utilisateur connecté (un visiteur est envoyé vers la connexion)
  root to: "projects#index"

  # Un projet et ses vues natives.
  resources :projects, only: [:index, :show, :new, :create] do
    resources :events, only: [:index, :show, :new, :create, :update, :destroy] # Timeline ; détail en fenêtre, ajouter, cocher, reporter, supprimer une tâche
    resources :documents, only: [:index, :show] do # Bibliothèque ; une pièce en fenêtre
      resource :file, only: [:show], controller: "document_files" # Ouvrir ou télécharger une version
    end
    resources :emails, only: [:show] # Un mail du projet, ouvert dans une fenêtre (Bibliothèque, Annuaire, fiche contact)
    resources :contacts, only: %i[index show update] # Annuaire et fiche d'un contact ; rôle et organisation modifiés dans la liste
    resources :invitations, only: [:create]
    resource :labels, only: %i[edit update], controller: "project_labels" # Libellés Gmail du projet (#7)
  end

  # Boîte Gmail reliée (#7) : explication, puis départ vers Google (POST /auth/google_oauth2, géré par OmniAuth).
  # Google revient sur la création ; un refus ou une erreur ramène sur l'explication, avec un message.
  # La fenêtre « Boîte Gmail » (#56) montre l'état de chaque boîte et lance une synchronisation à la demande.
  resources :mail_accounts, only: %i[index new] do
    resource :sync, only: [:create], controller: "mail_account_syncs" # « Synchroniser maintenant »
  end
  get "auth/google_oauth2/callback", to: "mail_accounts#create", as: :gmail_callback
  get "auth/failure", to: "mail_accounts#new", as: :gmail_failure

  # Confirmation explicite de l'adresse email.
  devise_scope :user do
    post "users/confirmation/confirm",
         to: "users/confirmations#confirm",
         as: :confirm_user_email
  end

  # Invitations de projets.
  get "invitations/:token", to: "invitations#show", as: :invitation
  post "invitations/:token/accept",
       to: "invitations#accept",
       as: :accept_invitation
  post "invitations/:token/register",
       to: "invitations#register",
       as: :register_invitation

  get "up" => "rails/health#show", as: :rails_health_check
end
