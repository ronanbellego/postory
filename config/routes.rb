Rails.application.routes.draw do
  devise_for :users, controllers: {
    confirmations: "users/confirmations"
  }

  # Accueil : les projets de l'utilisateur connecté
  root to: "projects#index"

  resources :projects, only: %i[index show new create] do
    resources :events, only: %i[index show new create update destroy]

    resources :documents, only: %i[index show] do
      resource :file, only: [:show], controller: "document_files"
    end

    resources :emails, only: [:show] do
      post :analyze, on: :member
    end

    resources :suggestions, only: [] do
      post :accept, on: :member
      post :reject, on: :member
    end

    resources :contacts, only: %i[index show update]
    resources :invitations, only: [:create]
  end

  devise_scope :user do
    post "users/confirmation/confirm",
         to: "users/confirmations#confirm",
         as: :confirm_user_email
  end

  get "invitations/:token", to: "invitations#show", as: :invitation
  post "invitations/:token/accept",
       to: "invitations#accept",
       as: :accept_invitation
  post "invitations/:token/register",
       to: "invitations#register",
       as: :register_invitation

  get "up" => "rails/health#show", as: :rails_health_check
end
