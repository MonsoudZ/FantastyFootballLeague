Rails.application.routes.draw do
  devise_for :users
  root "leagues#index"

  resources :leagues, only: [ :index, :show, :new, :create ] do
    post :advance_period, on: :member
    post :lock_period_scores, on: :member
    post :sync_nfl_week, on: :member
    patch :update_lock, on: :member
    patch :update_draft_settings, on: :member
    patch :update_period_automation, on: :member
    patch :update_scoring_settings, on: :member
    patch :update_waiver_automation, on: :member
    resource :draft, only: [], controller: "drafts" do
      post :start
      post :make_pick
      post :queue_player
      post :reorder_queued_player
      post :remove_queued_player
      post :start_nomination
      post :place_bid
      post :close_nomination
    end
    resources :fantasy_teams, only: :create
    resources :period_scores, only: :create do
      post :auto_calculate, on: :collection
    end
    resources :league_invites, only: [ :create, :destroy ]
    resources :nfl_import_runs, only: [] do
      post :retry, on: :member
    end
    resources :roster_spots, only: [ :create, :update, :destroy ]
    resources :waiver_claims, only: [ :create, :destroy ] do
      post :process_pending, on: :collection
    end
  end

  resources :league_invites, only: :show, param: :token do
    post :accept, on: :member
  end

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
