# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::SleepRecords', type: :request do
  let(:user) { User.create!(name: 'John Doe') }
  let(:other_user) { User.create!(name: 'Jane Smith') }

  describe 'POST /api/v1/sleep_records' do
    context 'when user has no active sleep record' do
      it 'creates a new sleep record (clock in) and returns all records ordered by created_at' do
        post '/api/v1/sleep_records', params: { user_id: user.id }

        expect(response).to have_http_status(:created)
        json_response = response.parsed_body

        expect(json_response).to be_an(Array)
        expect(json_response.size).to eq(1)

        record = json_response.first
        expect(record['id']).to be_present
        expect(record['clock_in_time']).to be_present
        expect(record['clock_out_time']).to be_nil
        expect(record['duration']).to be_nil

        expect(SleepRecord.count).to eq(1)
        expect(SleepRecord.last.user_id).to eq(user.id)
      end
    end

    context 'when user has an active sleep record' do
      let!(:active_record) do
        user.sleep_records.create!(clock_in_time: 8.hours.ago)
      end

      it 'updates the active record with clock_out_time (clock out) and returns all records' do
        post '/api/v1/sleep_records', params: { user_id: user.id }

        expect(response).to have_http_status(:created)
        json_response = response.parsed_body

        expect(json_response).to be_an(Array)
        expect(json_response.size).to eq(1)

        record = json_response.first
        expect(record['id']).to eq(active_record.id)
        expect(record['clock_in_time']).to be_present
        expect(record['clock_out_time']).to be_present
        expect(record['duration']).to be_present
        expect(record['duration']).to be > 0

        active_record.reload
        expect(active_record.clock_out_time).to be_present
        expect(active_record.duration).to be > 0
      end
    end

    context 'when user has completed records and creates new one' do
      let!(:completed_record) do
        user.sleep_records.create!(
          clock_in_time: 2.days.ago,
          clock_out_time: 2.days.ago + 8.hours
        )
      end

      it 'creates a new sleep record without affecting completed ones and returns all records ordered by created_at' do
        post '/api/v1/sleep_records', params: { user_id: user.id }

        expect(response).to have_http_status(:created)
        json_response = response.parsed_body

        expect(json_response).to be_an(Array)
        expect(json_response.size).to eq(2)

        # Should be ordered by created_at (oldest first)
        expect(json_response.first['id']).to eq(completed_record.id)
        expect(json_response.second['id']).not_to eq(completed_record.id)
        expect(json_response.second['clock_in_time']).to be_present
        expect(json_response.second['clock_out_time']).to be_nil

        expect(SleepRecord.count).to eq(2)
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        post '/api/v1/sleep_records', params: { user_id: 999_999 }

        expect(response).to have_http_status(:not_found)
        json_response = response.parsed_body
        expect(json_response['error']).to be_present
      end
    end

    context 'when user_id is missing' do
      it 'returns unprocessable entity error' do
        post '/api/v1/sleep_records'

        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe 'GET /api/v1/users/:user_id/sleep_records' do
    let!(:record1) do
      user.sleep_records.create!(
        clock_in_time: 3.days.ago,
        clock_out_time: 3.days.ago + 7.hours,
        created_at: 3.days.ago
      )
    end
    let!(:record2) do
      user.sleep_records.create!(
        clock_in_time: 1.day.ago,
        clock_out_time: 1.day.ago + 8.hours,
        created_at: 1.day.ago
      )
    end
    let!(:other_user_record) do
      other_user.sleep_records.create!(
        clock_in_time: 2.days.ago,
        clock_out_time: 2.days.ago + 6.hours
      )
    end

    it 'returns all user sleep records ordered by created_at desc with pagination' do
      get "/api/v1/users/#{user.id}/sleep_records"

      expect(response).to have_http_status(:ok)
      json_response = response.parsed_body

      expect(json_response['data']).to be_an(Array)
      expect(json_response['data'].length).to eq(2)

      # Check ordering by created_at desc (newest first)
      expect(json_response['data'].first['id']).to eq(record2.id)
      expect(json_response['data'].second['id']).to eq(record1.id)

      # Check that only user's records are returned
      record_ids = json_response['data'].map { |r| r['id'] }
      expect(record_ids).not_to include(other_user_record.id)

      # Check pagination metadata
      expect(json_response['meta']).to be_present
      expect(json_response['meta']['current_page']).to eq(1)
      expect(json_response['meta']['total_count']).to eq(2)
      expect(json_response['meta']['total_pages']).to eq(1)
    end

    it 'returns proper sleep record structure' do
      get "/api/v1/users/#{user.id}/sleep_records"

      expect(response).to have_http_status(:ok)
      json_response = response.parsed_body

      first_record = json_response['data'].first
      expect(first_record).to have_key('id')
      expect(first_record).to have_key('clock_in_time')
      expect(first_record).to have_key('clock_out_time')
      expect(first_record).to have_key('duration')
      expect(first_record).to have_key('created_at')
    end

    it 'returns empty array when user has no sleep records' do
      new_user = User.create!(name: 'New User')

      get "/api/v1/users/#{new_user.id}/sleep_records"

      expect(response).to have_http_status(:ok)
      json_response = response.parsed_body
      expect(json_response['data']).to eq([])
      expect(json_response['meta']['total_count']).to eq(0)
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        get '/api/v1/users/999999/sleep_records'

        expect(response).to have_http_status(:not_found)
        json_response = response.parsed_body
        expect(json_response['error']).to eq('User not found')
      end
    end

    context 'pagination' do
      let(:paginated_user) { User.create!(name: 'Paginated User') }

      before do
        # Create 55 sleep records for pagination testing
        55.times do |i|
          paginated_user.sleep_records.create!(
            clock_in_time: (i + 1).days.ago,
            clock_out_time: (i + 1).days.ago + 8.hours,
            created_at: (i + 1).days.ago
          )
        end
      end

      it 'returns first page with default limit of 50' do
        get "/api/v1/users/#{paginated_user.id}/sleep_records"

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
        get "/api/v1/users/#{paginated_user.id}/sleep_records?page=2"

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
        get "/api/v1/users/#{paginated_user.id}/sleep_records?per_page=10"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        expect(json_response['data'].size).to eq(10)
        expect(json_response['meta']['per_page']).to eq(10)
        expect(json_response['meta']['total_pages']).to eq(6)
      end

      it 'caps per_page at 100' do
        get "/api/v1/users/#{paginated_user.id}/sleep_records?per_page=200"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        expect(json_response['data'].size).to eq(55) # All records
        expect(json_response['meta']['per_page']).to eq(100)
      end

      it 'orders records by created_at desc (newest first)' do
        get "/api/v1/users/#{paginated_user.id}/sleep_records?per_page=5"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        # First record should be the most recent (1 day ago)
        # Last record should be older (5 days ago)
        records = json_response['data']
        expect(records.size).to eq(5)

        # Verify ordering - newest first
        first_created = Time.zone.parse(records.first['created_at'])
        last_created = Time.zone.parse(records.last['created_at'])
        expect(first_created).to be > last_created
      end
    end
  end
end
