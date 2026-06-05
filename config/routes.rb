Crowdbylt::Engine.routes.draw do
  root "build_cards#index"
  resources :cards, controller: :build_cards, only: %i[index new create show] do
    member do
      post :vote
      post :stage_action
    end
  end

  namespace :admin do
    get "ai-agent-integration", to: "integrations#show", as: :ai_agent_integration
    post "ai-agent-integration/test-connection", to: "integrations#test_connection", as: :test_ai_agent_integration
    post "ai-agent-integration/environment", to: "integrations#update_environment", as: :ai_agent_integration_environment

    resources :cards, controller: :build_cards, only: %i[index show destroy] do
      member do
        get :refinement
        post :refinement
        patch :transition
      end
    end
  end

  namespace :callbacks do
    resources :build_runs, only: [] do
      member do
        post :update
      end
    end
  end

  resources :build_runs, only: [] do
    resources :result_votes, only: :create
  end
end
