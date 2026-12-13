Rails.application.routes.draw do
  resources :audits, only: %i[index show]
  get "reports/resident_monthly/:resident_id", to: "reports/resident_monthly#show", as: :resident_monthly_report
  resources :daily_records, only: %i[index show new create edit update]
  resources :devices, only: %i[index create destroy]
  get "dashboard", to: "dashboard#index", as: :dashboard
  namespace :admin do
    resources :users, only: %i[index show new create edit update]
  end
  resources :residents, except: :destroy do
    resource :photo, only: :show, module: :residents
  end
  get "home/index"
  get "home/show"
  devise_for :users
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#index"
end
