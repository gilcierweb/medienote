require "sidekiq/web"

Rails.application.routes.draw do
  # Devise's failure app prefixes the mount path; send it back to the main sign in.
  get "/sidekiq/users/sign_in", to: redirect("/users/sign_in")

  authenticate :user, ->(user) { user.has_role?(:admin) } do
    mount Sidekiq::Web => "/sidekiq"
  end

  resources :report_exports, only: %i[create show]
  namespace :api do
    namespace :v1 do
      namespace :offline do
        resources :round_packages, only: :create
        resources :synchronizations, only: :create
      end
    end
  end
  namespace :family do
    resources :residents, only: %i[index show]
  end
  resources :audits, only: %i[index show]
  resources :incidents, only: :index
  get "search", to: "searches#show", as: :search
  resources :access_logs, only: :index
  get "reports/resident_monthly/:resident_id", to: "reports/resident_monthly#show", as: :resident_monthly_report
  resources :daily_records, only: %i[index show new create edit update] do
    resource :addendum, only: :create, controller: "daily_record_addenda"
    member { patch :reopen }
  end
  resources :devices, only: %i[index create destroy]
  resource :two_factor, only: %i[show create destroy], controller: "two_factors"
  get "two_factor/verify", to: "two_factors#verify_form", as: :verify_two_factor
  post "two_factor/verify", to: "two_factors#verify"
  post "two_factor/recovery_codes", to: "two_factors#recovery_codes", as: :two_factor_recovery_codes
  get "dashboard", to: "dashboard#index", as: :dashboard
  namespace :admin do
    resources :users, only: %i[index show new create edit update]
  end
  resources :residents, except: :destroy do
    resource :photo, only: :show, module: :residents
    resources :medication_prescriptions, only: %i[index new create show], module: :residents do
      member { patch :discontinue }
      resources :administrations, only: :create, controller: "medication_administrations" do
        member { patch :check }
      end
    end
    resources :allergies, only: %i[create destroy], module: :residents
    resources :data_subject_requests, only: %i[index new create show update], module: :residents do
      member { get :export }
    end
    resources :consents, only: %i[create], module: :residents do
      member { patch :revoke }
    end
    resources :family_members, only: %i[index create], module: :residents do
      member { patch :revoke }
    end
  end
  get "home/index"
  get "home/show"
  devise_for :users
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # Single-template endpoints: pin the format so the Accept header cannot change it.
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest, defaults: { format: :json }
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker, defaults: { format: :js }

  # Defines the root path route ("/")
  root "home#index"
end
