# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Follows', type: :request do
  let(:follower) { User.create!(name: 'Alice') }
  let(:followee) { User.create!(name: 'Bob') }

  describe 'POST /api/v1/follows' do
    context 'with valid parameters' do
      it 'creates a new follow relationship' do
        follow_params = {
          follower_id: follower.id,
          followee_id: followee.id
        }

        expect do
          post '/api/v1/follows', params: follow_params
        end.to change(Follow, :count).by(1)

        expect(response).to have_http_status(:created)
        json_response = response.parsed_body

        expect(json_response['id']).to be_present
        expect(json_response['follower']['id']).to eq(follower.id)
        expect(json_response['follower']['name']).to eq(follower.name)
        expect(json_response['followee']['id']).to eq(followee.id)
        expect(json_response['followee']['name']).to eq(followee.name)
        expect(json_response['created_at']).to be_present
      end
    end

    context 'with missing parameters' do
      it 'returns unprocessable entity when follower_id is missing' do
        follow_params = {
          followee_id: followee.id
        }

        post '/api/v1/follows', params: follow_params

        expect(response).to have_http_status(:unprocessable_content)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end

      it 'returns unprocessable entity when followee_id is missing' do
        follow_params = {
          follower_id: follower.id
        }

        post '/api/v1/follows', params: follow_params

        expect(response).to have_http_status(:unprocessable_content)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end

      it 'returns unprocessable entity when follow parameter is missing' do
        post '/api/v1/follows', params: {}

        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'with invalid user ids' do
      it 'returns unprocessable entity when follower does not exist' do
        follow_params = {
          follower_id: 999_999,
          followee_id: followee.id
        }

        post '/api/v1/follows', params: follow_params

        expect(response).to have_http_status(:unprocessable_content)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end

      it 'returns unprocessable entity when followee does not exist' do
        follow_params = {
          follower_id: follower.id,
          followee_id: 999_999
        }

        post '/api/v1/follows', params: follow_params

        expect(response).to have_http_status(:unprocessable_content)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end
    end

    context 'when follow relationship already exists' do
      let!(:existing_follow) do
        Follow.create!(follower: follower, followee: followee)
      end

      it 'returns unprocessable entity due to unique constraint' do
        follow_params = {
          follower_id: follower.id,
          followee_id: followee.id
        }

        post '/api/v1/follows', params: follow_params

        expect(response).to have_http_status(:unprocessable_content)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end
    end

    context 'when user tries to follow themselves' do
      it 'returns unprocessable entity due to self-follow validation' do
        follow_params = {
          follower_id: follower.id,
          followee_id: follower.id
        }

        expect do
          post '/api/v1/follows', params: follow_params
        end.not_to change(Follow, :count)

        expect(response).to have_http_status(:unprocessable_content)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end
    end
  end

  describe 'DELETE /api/v1/follows/:id' do
    let!(:follow) { Follow.create!(follower: follower, followee: followee) }

    context 'when follow exists' do
      it 'deletes the follow relationship' do
        expect do
          delete "/api/v1/follows/#{follow.id}"
        end.to change(Follow, :count).by(-1)

        expect(response).to have_http_status(:no_content)
        expect(response.body).to be_empty
      end
    end

    context 'when follow does not exist' do
      it 'returns not found error' do
        delete '/api/v1/follows/999999'

        expect(response).to have_http_status(:not_found)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end
    end
  end
end
