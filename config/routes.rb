Rails.application.routes.draw do
  devise_for :users, controllers: {
    confirmations: "users/confirmations"
  }

  root to: "projects#index"

  resources :projects, only: [:index, :show, :new, :create] do
    resources :events, only: [:index, :show, :new, :create, :update, :destroy]
    resources :documents, only: [:index, :show] do
      post :analyze, on: :member
      resource :file, only: [:show], controller: "document_files"
    end
    resources :emails, only: [:show] do
      post :analyze, on: :member
      resource :removal, only: %i[create destroy], controller: "email_removals"
    end
    resources :raw_emails, only: [:index]
    resources :suggestions, only: [] do
      post :accept, on: :member
      post :reject, on: :member
    end
    resource :reading, only: [:create], controller: "project_readings"
    resources :contacts, only: %i[index show update]
    resources :invitations, only: %i[new create] # Fenêtre « Régler le partage », ouverte depuis l’accueil (#152)
    resource :labels, only: %i[edit update], controller: "project_labels"
  end

  resources :search_conversations, only: %i[index show create] do
    post :ask, on: :member
  end

  resources :mail_accounts, only: %i[index new] do
    resource :sync, only: [:create], controller: "mail_account_syncs"
    resource :link, only: [:destroy], controller: "mail_account_links"
  end
  get "auth/google_oauth2/callback", to: "mail_accounts#create", as: :gmail_callback
  get "auth/failure", to: "mail_accounts#new", as: :gmail_failure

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
