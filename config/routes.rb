Rails.application.routes.draw do
  # Parent Dashboard
  namespace :parent_dashboard do
    get :index
    get :child_stats
    get :viewing_rules
    get :allowed_channels
    get :blocked_channels
    
    # Channel management actions
    post :add_allowed_channel
    delete :remove_allowed_channel
    post :add_blocked_channel
    delete :remove_blocked_channel
    
    # API endpoints for Chrome Extension
    get 'api/channel_filter_list'
    post 'api/report_watch'
  end
  
  devise_for :users
  
  # Root path - 메인페이지를 채널검색 페이지로 설정
  root "search#index"
  
  # Channels
  resources :channels do
    resources :reviews, only: [:create, :destroy]
    member do
      get :videos
      get :analysis
    end
    collection do
      get :search
    end
  end
  
  # Categories
  resources :categories, only: [:index, :show]
  
  # Community
  resources :community_posts do
    resources :comments, only: [:create, :destroy]
    member do
      patch :increment_views
    end
  end
  
  # User Dashboard
  namespace :dashboard do
    resources :children
    resources :reviews, only: [:index]
    get :favorites
    get :profile
  end
  
  # Admin
  namespace :admin do
    root to: "channels#index"
    resources :channels do
      member do
        patch :approve
        patch :reject
        post :analyze
      end
      
      collection do
        post :bulk_actions
        get :search_youtube
        post :import_from_youtube
      end
    end
    resources :categories
    resources :users, only: [:index, :show]
    resources :channel_analyses, only: [:create, :update]
  end
  
  # API for YouTube integration
  namespace :api do
    namespace :v1 do
      resources :channels, only: [:show] do
        member do
          post :sync
        end
      end
    end
  end
  
  # Search
  get "search", to: "search#index"
  post "search/analyze_youtube_channel", to: "search#analyze_youtube_channel"
  post "search/quick_add_channel", to: "search#quick_add_channel"

  # Static pages
  get "about", to: "pages#about"
  get "privacy", to: "pages#privacy"
  get "terms", to: "pages#terms"
  
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check
end