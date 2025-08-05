# frozen_string_literal: true

Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      resources :sleep_records, only: [:create]
      resources :follows, only: %i[create destroy]

      resources :users, only: [:index] do
        resources :sleep_records, only: [:index]

        member do
          get 'friends/sleep_records', to: 'friends#sleep_records'
        end
      end
    end
  end
end
