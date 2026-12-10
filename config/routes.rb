Rails.application.routes.draw do
  devise_for :users, controllers: {
    confirmations: "users/confirmations",
    registrations: "users/registrations" # « Supprimer mon compte » efface ses données en arrière-plan (#165)
  }

  # Accueil : les projets de l'utilisateur connecté (un visiteur est envoyé vers la connexion)
  root to: "projects#index"

  # Un projet et ses vues natives.
  resources :projects, only: [:index, :show, :new, :create, :edit, :update] do
    resources :events, only: [:index, :show, :new, :create, :update, :destroy] # Timeline ; détail en fenêtre, ajouter une tâche ou un événement, cocher, reporter, supprimer
    resources :documents, only: %i[index show new create update] do # Bibliothèque ; une pièce en fenêtre, ajouter une pièce, changer son étiquette
      post :analyze, on: :member # Demander à l'agent d'analyser la version en vigueur de la pièce (#173)
      resource :file, only: [:show], controller: "document_files" # Ouvrir ou télécharger une version
      resource :review, only: [:update], controller: "document_reviews" # Accepter ou refuser une pièce jointe (#172)
    end
    resources :emails, only: [:show] do # Un mail du projet, ouvert dans une fenêtre (Bibliothèque, Annuaire, fiche contact)
      post :analyze, on: :member # Demander à l'agent d'analyser le mail (#137)
      # « Retirer de ce projet » (POST) et « Remettre dans ce projet » (DELETE) (#19)
      resource :removal, only: %i[create destroy], controller: "email_removals"
      # « Lire le mail » dans la vue Tableau (#226) : l'agent lit la conversation du mail
      resource :reading, only: [:create], controller: "email_readings"
    end
    resources :notes, only: %i[new create] # Ajouter une note à la Bibliothèque, depuis le bouton « + »
    resource :export, only: [:new], controller: "project_exports" # Fenêtre « Exporter les données »
    resource :sync, only: [:create], controller: "project_syncs" # « Actualiser les mails » : synchronise les boîtes du projet
    resources :raw_emails, only: [:index] # Données brutes : les mails lus, filtrés, exportables en CSV ou JSON (#19)
    resource :email_erasure, only: [:create] # Effacer les mails choisis dans les Données brutes (#165)
    resource :erasure, only: %i[new create], controller: "project_erasures" # Supprimer le projet et ses données (#165)
    # Suggestions de l'agent, sous leur mail dans la Timeline et dans la fenêtre du mail (#137) ;
    # « Modifier » ouvre un formulaire prérempli, dont l'enregistrement accepte la suggestion corrigée (#40)
    # « Tout accepter » (#41) : les suggestions à examiner d'un mail (email_id) ou de toute la Timeline
    resources :suggestion_acceptances, only: [:create]
    resources :suggestions, only: %i[edit update] do
      post :accept, on: :member # Ajouter à la Timeline
      post :reject, on: :member # Refuser
    end
    # Lecture des conversations du projet par l'agent (#148) : « Faire lire par l'agent » depuis la Timeline
    resource :reading, only: [:create], controller: "project_readings"
    resources :contacts, only: %i[index show update] do # Annuaire et fiche d'un contact ; rôle et organisation modifiés dans la liste
      resource :review, only: [:update], controller: "contact_reviews" # Accepter ou refuser un contact (#172)
    end
    resources :invitations, only: %i[new create] # Fenêtre « Régler le partage », ouverte depuis l'accueil (#152)
    resource :labels, only: %i[edit update], controller: "project_labels" # Libellés Gmail du projet (#7)
  end

  # Assistant de recherche de la barre du bas (#173) : conversations privées de l'utilisateur, questions posées
  resources :search_conversations, only: %i[index show create] do
    post :ask, on: :member
  end

  # Boîte Gmail reliée (#7) : explication, puis départ vers Google (POST /auth/google_oauth2, géré par OmniAuth).
  # Google revient sur la création ; un refus ou une erreur ramène sur l'explication, avec un message.
  # La fenêtre « Boîte Gmail » (#56) montre l'état de chaque boîte et lance une synchronisation à la demande.
  resources :mail_accounts, only: %i[index new] do
    resource :sync, only: [:create], controller: "mail_account_syncs" # « Synchroniser maintenant »
    resource :link, only: [:destroy], controller: "mail_account_links" # « Délier cette boîte » (#164)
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
