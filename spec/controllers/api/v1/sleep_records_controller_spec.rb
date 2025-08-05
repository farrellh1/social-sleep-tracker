# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::SleepRecordsController, type: :controller do
  let(:user) { User.create!(name: 'John') }

  describe 'POST #create' do
    context 'when user has no active sleep record' do
      it 'creates a new sleep record and returns all records' do
        post :create, params: { user_id: user.id }

        expect(response).to have_http_status(:created)
        json_response = response.parsed_body

        expect(json_response).to be_an(Array)
        expect(json_response.size).to eq(1)

        record = json_response.first
        expect(record['clock_in_time']).to be_present
        expect(record['clock_out_time']).to be_nil

        expect(SleepRecord.count).to eq(1)
      end
    end

    context 'when user has an active sleep record' do
      let!(:active_record) do
        user.sleep_records.create!(clock_in_time: 8.hours.ago)
      end

      it 'updates the active record with clock_out_time and returns all records' do
        post :create, params: { user_id: user.id }

        expect(response).to have_http_status(:created)
        json_response = response.parsed_body

        expect(json_response).to be_an(Array)
        expect(json_response.size).to eq(1)

        record = json_response.first
        expect(record['id']).to eq(active_record.id)
        expect(record['clock_out_time']).to be_present
        expect(record['duration']).to be_present
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        post :create, params: { user_id: 999 }

        expect(response).to have_http_status(:not_found)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end
    end
  end

  describe 'GET #index' do
    let!(:record1) { user.sleep_records.create!(clock_in_time: 2.days.ago, created_at: 2.days.ago) }
    let!(:record2) { user.sleep_records.create!(clock_in_time: 1.day.ago, created_at: 1.day.ago) }

    it 'returns all user sleep records ordered by created_at' do
      get :index, params: { user_id: user.id }

      expect(response).to have_http_status(:ok)
      json_response = response.parsed_body

      expect(json_response['data']).to be_an(Array)
      expect(json_response['data'].length).to eq(2)
      expect(json_response['data'].first['id']).to eq(record2.id)
      expect(json_response['data'].second['id']).to eq(record1.id)
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        get :index, params: { user_id: 999 }

        expect(response).to have_http_status(:not_found)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end
    end
  end
end
