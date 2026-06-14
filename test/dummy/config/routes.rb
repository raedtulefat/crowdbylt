Rails.application.routes.draw do
  mount Crowdbylt::Engine => "/crowdbylt", as: :crowdbylt

  get '/bot_test', to: 'bot#ping'
end
