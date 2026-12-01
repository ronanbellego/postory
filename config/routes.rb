Rails.application.routes.draw do
  devise_for :users

  # Un utilisateur connecté arrive directement sur ses projets ; les autres voient la page d'accueil.
  authenticated :user do
    root "projects#index", as: :authenticated_root
  end
  root to: "pages#home"

  # Un projet et ses vues natives.
  # Le Tableau de bord est la page du projet (projects#show) ; la Timeline, la
  # Bibliothèque et l'Annuaire sont les listes des ressources du projet.
  resources :projects, only: [:index, :show] do
    resources :events, only: [:index]     # Timeline
    resources :documents, only: [:index]  # Bibliothèque
    resources :contacts, only: [:index]   # Annuaire
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
end
