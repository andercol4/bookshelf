Rails.application.routes.draw do
  resource :session, only: [:new, :create, :destroy]
  resources :passwords, param: :token, only: [:new, :create, :edit, :update]
  resources :invitations, param: :token, only: [:new, :create, :show, :update]
  root to: "books#index"

  resources :libraries
  resources :books do
    collection do
      get :new_import
      post :import
    end
    resources :book_series_positions, only: [:new, :create, :edit, :update, :destroy]
    resources :book_copies, only: [:new, :create, :edit, :update, :destroy]
  end
  resources :authors
  resources :series

  # Admin-only via AdminController
  namespace :admin do
    resources :users, only: [:index, :update]
  end
  mount MissionControl::Jobs::Engine, at: "/jobs"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
end
