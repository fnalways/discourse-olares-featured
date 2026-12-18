# frozen_string_literal: true
OlaresFeatured::Engine.routes.draw do
  get "/manage" => "cards#manage"
  get "/feed" => "cards#feed"
  get "/preview" => "cards#preview"
  post "/uploads" => "cards#upload"
  resources :cards, only: %i[index create update] do
    post :move, on: :member
  end
end
