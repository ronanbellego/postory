Rails.application.routes.draw do
  devise_for :users, controllers: {
    confirmations: "users/confirmations"
  }

  # Accueil : les projets de l'utilisateur connecté (un visiteur est envoyé vers la connexion)
  root to: "projects#index"

  # Un projet et ses vues natives.
  resources :projects, only: [:index, :show, :new, :create] do
    resources :events, only: [:index, :new, :create, :update, :destroy] # Timeline ; ajouter, cocher, reporter, supprimer une tâche
    resources :documents, only: [:index]
    resources :emails, only: [:show] # Mail source d'une pièce, ouvert dans une fenêtre depuis la Bibliothèque
    resources :contacts, only: %i[index show update] # Annuaire et fiche d'un contact ; rôle et organisation modifiés dans la liste
    resources :invitations, only: [:create]
  end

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
