# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Users', type: :request do
  describe 'GET /api/v1/users' do
    let!(:user1) { User.create!(name: 'Alice') }
    let!(:user2) { User.create!(name: 'Bob') }
    let!(:user3) { User.create!(name: 'Charlie') }

    it 'returns all users ordered by name with pagination' do
      get '/api/v1/users'

      expect(response).to have_http_status(:ok)
      json_response = response.parsed_body

      expect(json_response['data']).to be_an(Array)
      expect(json_response['data'].length).to eq(3)

      # Check ordering by name (alphabetical)
      expect(json_response['data'].first['name']).to eq('Alice')
      expect(json_response['data'].second['name']).to eq('Bob')
      expect(json_response['data'].third['name']).to eq('Charlie')

      # Check pagination metadata
      expect(json_response['meta']).to be_present
      expect(json_response['meta']['current_page']).to eq(1)
      expect(json_response['meta']['total_count']).to eq(3)
      expect(json_response['meta']['total_pages']).to eq(1)
      expect(json_response['meta']['next_page']).to be_nil
      expect(json_response['meta']['prev_page']).to be_nil
    end

    it 'returns proper user structure' do
      get '/api/v1/users'

      expect(response).to have_http_status(:ok)
      json_response = response.parsed_body

      first_user = json_response['data'].first
      expect(first_user).to have_key('id')
      expect(first_user).to have_key('name')
      expect(first_user).to have_key('created_at')
      expect(first_user['id']).to be_present
      expect(first_user['name']).to be_present
      expect(first_user['created_at']).to be_present
    end

    it 'returns empty array when no users exist' do
      User.destroy_all

      get '/api/v1/users'

      expect(response).to have_http_status(:ok)
      json_response = response.parsed_body
      expect(json_response['data']).to eq([])
      expect(json_response['meta']['total_count']).to eq(0)
    end

    context 'pagination' do
      before do
        User.destroy_all
        # Create 55 users for pagination testing
        55.times do |i|
          User.create!(name: "User#{i.to_s.rjust(2, '0')}")
        end
      end

      it 'returns first page with default limit of 50' do
        get '/api/v1/users'

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        expect(json_response['data'].size).to eq(50)
        expect(json_response['meta']['current_page']).to eq(1)
        expect(json_response['meta']['total_count']).to eq(55)
        expect(json_response['meta']['total_pages']).to eq(2)
        expect(json_response['meta']['next_page']).to eq(2)
        expect(json_response['meta']['prev_page']).to be_nil
      end

      it 'returns second page with remaining records' do
        get '/api/v1/users?page=2'

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        expect(json_response['data'].size).to eq(5)
        expect(json_response['meta']['current_page']).to eq(2)
        expect(json_response['meta']['total_count']).to eq(55)
        expect(json_response['meta']['total_pages']).to eq(2)
        expect(json_response['meta']['next_page']).to be_nil
        expect(json_response['meta']['prev_page']).to eq(1)
      end

      it 'respects custom per_page parameter' do
        get '/api/v1/users?per_page=10'

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        expect(json_response['data'].size).to eq(10)
        expect(json_response['meta']['per_page']).to eq(10)
        expect(json_response['meta']['total_pages']).to eq(6)
      end

      it 'caps per_page at 100' do
        get '/api/v1/users?per_page=200'

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        expect(json_response['data'].size).to eq(55) # All records
        expect(json_response['meta']['per_page']).to eq(100)
      end

      it 'orders users by name alphabetically' do
        get '/api/v1/users?per_page=5'

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        # Verify ordering - alphabetical by name
        records = json_response['data']
        expect(records.size).to eq(5)

        names = records.map { |r| r['name'] }
        expect(names).to eq(names.sort)
      end
    end
  end
end
