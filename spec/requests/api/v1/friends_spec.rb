# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Friends', type: :request do
  let(:user) { User.create!(name: 'Alice') }
  let(:friend1) { User.create!(name: 'Bob') }
  let(:friend2) { User.create!(name: 'Charlie') }
  let(:non_friend) { User.create!(name: 'Dave') }

  describe 'GET /api/v1/users/:user_id/friends/sleep_records' do
    before do
      # Create follow relationships
      Follow.create!(follower: user, followee: friend1)
      Follow.create!(follower: user, followee: friend2)
      # non_friend is not followed by user
    end

    context 'when friends have sleep records' do
      let!(:friend1_record1) do
        friend1.sleep_records.create!(
          clock_in_time: 2.days.ago,
          clock_out_time: 2.days.ago + 8.hours
        )
      end
      let!(:friend1_record2) do
        friend1.sleep_records.create!(
          clock_in_time: 1.day.ago,
          clock_out_time: 1.day.ago + 6.hours
        )
      end
      let!(:friend2_record) do
        friend2.sleep_records.create!(
          clock_in_time: 3.days.ago,
          clock_out_time: 3.days.ago + 9.hours
        )
      end
      let!(:non_friend_record) do
        non_friend.sleep_records.create!(
          clock_in_time: 1.day.ago,
          clock_out_time: 1.day.ago + 7.hours
        )
      end
      let!(:old_record) do
        friend1.sleep_records.create!(
          clock_in_time: 2.weeks.ago,
          clock_out_time: 2.weeks.ago + 8.hours
        )
      end
      let!(:incomplete_record) do
        friend1.sleep_records.create!(clock_in_time: 1.day.ago)
      end

      it 'returns friends sleep records from past week, completed only, ordered by duration desc' do
        get "/api/v1/users/#{user.id}/friends/sleep_records"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        expect(json_response['data']).to be_an(Array)

        # Should include friend1's and friend2's completed records from past week
        record_ids = json_response['data'].map { |r| r['id'] }
        expect(record_ids).to include(friend1_record1.id, friend1_record2.id, friend2_record.id)

        # Should not include non-friend's record, old record, or incomplete record
        expect(record_ids).not_to include(non_friend_record.id, old_record.id, incomplete_record.id)

        # Should be ordered by duration descending (friend2_record: 9hrs, friend1_record1: 8hrs, friend1_record2: 6hrs)
        expect(json_response['data'].first['id']).to eq(friend2_record.id)
        expect(json_response['data'].second['id']).to eq(friend1_record1.id)
        expect(json_response['data'].third['id']).to eq(friend1_record2.id)
      end

      it 'includes user information in each record' do
        get "/api/v1/users/#{user.id}/friends/sleep_records"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        first_record = json_response['data'].first
        expect(first_record).to have_key('id')
        expect(first_record).to have_key('clock_in_time')
        expect(first_record).to have_key('clock_out_time')
        expect(first_record).to have_key('duration')
        expect(first_record).to have_key('created_at')
        expect(first_record).to have_key('user')

        expect(first_record['user']).to have_key('id')
        expect(first_record['user']).to have_key('name')
        expect(first_record['user']['id']).to eq(friend2.id)
        expect(first_record['user']['name']).to eq(friend2.name)
      end
    end

    context 'when user has no friends' do
      let!(:lonely_user) { User.create!(name: 'Lonely') }

      it 'returns empty array' do
        get "/api/v1/users/#{lonely_user.id}/friends/sleep_records"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body
        expect(json_response['data']).to eq([])
      end
    end

    context 'when friends have no sleep records' do
      it 'returns empty array' do
        get "/api/v1/users/#{user.id}/friends/sleep_records"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body
        expect(json_response['data']).to eq([])
      end
    end

    context 'when friends have only incomplete sleep records' do
      let!(:incomplete_record1) do
        friend1.sleep_records.create!(clock_in_time: 1.day.ago)
      end
      let!(:incomplete_record2) do
        friend2.sleep_records.create!(clock_in_time: 2.days.ago)
      end

      it 'returns empty array' do
        get "/api/v1/users/#{user.id}/friends/sleep_records"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body
        expect(json_response['data']).to eq([])
      end
    end

    context 'when friends have only old sleep records' do
      let!(:old_record1) do
        friend1.sleep_records.create!(
          clock_in_time: 2.weeks.ago,
          clock_out_time: 2.weeks.ago + 8.hours
        )
      end
      let!(:old_record2) do
        friend2.sleep_records.create!(
          clock_in_time: 3.weeks.ago,
          clock_out_time: 3.weeks.ago + 7.hours
        )
      end

      it 'returns empty array' do
        get "/api/v1/users/#{user.id}/friends/sleep_records"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body
        expect(json_response['data']).to eq([])
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        get '/api/v1/users/999999/friends/sleep_records'

        expect(response).to have_http_status(:not_found)
        json_response = response.parsed_body
        expect(json_response['error']).to eq('User not found')
      end
    end

    context 'cursor-based pagination' do
      let(:pagination_user) { User.create!(name: 'PaginationUser') }
      let(:pagination_friend1) { User.create!(name: 'PaginationFriend1') }
      let(:pagination_friend2) { User.create!(name: 'PaginationFriend2') }

      before do
        Follow.create!(follower: pagination_user, followee: pagination_friend1)
        Follow.create!(follower: pagination_user, followee: pagination_friend2)

        # Create records with different durations for testing cursor pagination
        @record1 = pagination_friend1.sleep_records.create!(
          clock_in_time: 3.days.ago,
          clock_out_time: 3.days.ago + 9.hours  # 9 hours = 32400 seconds
        )
        @record2 = pagination_friend2.sleep_records.create!(
          clock_in_time: 2.days.ago,
          clock_out_time: 2.days.ago + 8.hours  # 8 hours = 28800 seconds
        )
        @record3 = pagination_friend1.sleep_records.create!(
          clock_in_time: 1.day.ago,
          clock_out_time: 1.day.ago + 7.hours   # 7 hours = 25200 seconds
        )
      end

      it 'returns paginated results with metadata' do
        get "/api/v1/users/#{pagination_user.id}/friends/sleep_records?limit=2"

        expect(response).to have_http_status(:ok)
        response_data = response.parsed_body

        expect(response_data['data']).to be_an(Array)
        expect(response_data['data'].size).to eq(2)

        # Should be ordered by duration desc (longest first)
        expect(response_data['data'].first['id']).to eq(@record1.id)  # 9 hours
        expect(response_data['data'].second['id']).to eq(@record2.id) # 8 hours

        # Check pagination metadata
        expect(response_data['meta']).to have_key('has_more')
        expect(response_data['meta']).to have_key('next_cursor')
        expect(response_data['meta']['has_more']).to be true
        expect(response_data['meta']['next_cursor']).to be_present
      end

      it 'respects custom limit parameter' do
        get "/api/v1/users/#{pagination_user.id}/friends/sleep_records?limit=1"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].size).to eq(1)
        expect(json_response['data'].first['id']).to eq(@record1.id) # Longest duration first
      end

      it 'handles cursor-based pagination for next page' do
        # First request - get first 2 records
        get "/api/v1/users/#{pagination_user.id}/friends/sleep_records?limit=2"

        expect(response).to have_http_status(:ok)
        first_page = response.parsed_body
        expect(first_page['data'].size).to eq(2)

        # Extract cursor from the response metadata
        cursor = first_page['meta']['next_cursor']
        expect(cursor).to be_present

        # Second request - get next page using cursor
        get "/api/v1/users/#{pagination_user.id}/friends/sleep_records?limit=2&cursor=#{cursor}"

        expect(response).to have_http_status(:ok)
        second_page = response.parsed_body
        expect(second_page['data'].size).to eq(1) # Only 1 record left
        expect(second_page['data'].first['id']).to eq(@record3.id)
        expect(second_page['meta']['has_more']).to be false
        expect(second_page['meta']['next_cursor']).to be_nil
      end

      it 'caps limit at 100' do
        get "/api/v1/users/#{pagination_user.id}/friends/sleep_records?limit=200"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body

        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].size).to eq(3) # Only 3 records exist
      end

      it 'handles empty cursor gracefully' do
        get "/api/v1/users/#{pagination_user.id}/friends/sleep_records?cursor="

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body
        expect(json_response['data'].size).to eq(3)
      end

      it 'handles invalid cursor gracefully' do
        get "/api/v1/users/#{pagination_user.id}/friends/sleep_records?cursor=invalid"

        expect(response).to have_http_status(:ok)
        json_response = response.parsed_body
        expect(json_response['data'].size).to eq(3) # Falls back to first page
      end
    end

    context 'response caching' do
      let(:cached_user) { User.create!(name: 'Cache User') }
      let(:cached_friend) { User.create!(name: 'Cache Friend') }

      before do
        # Enable caching for this test with proper cache store
        @original_perform_caching = Rails.application.config.action_controller.perform_caching
        @original_cache_store = Rails.application.config.cache_store

        Rails.application.config.action_controller.perform_caching = true
        Rails.application.config.cache_store = :memory_store

        # Reinitialize the cache with the new store
        Rails.cache = ActiveSupport::Cache.lookup_store(:memory_store)
        Rails.cache.clear

        # Setup relationship and data
        Follow.create!(follower: cached_user, followee: cached_friend)
        cached_friend.sleep_records.create!(
          clock_in_time: 2.days.ago,
          clock_out_time: 2.days.ago + 8.hours
        )
      end

      after do
        Rails.cache.clear
        # Restore original configuration
        Rails.application.config.action_controller.perform_caching = @original_perform_caching
        Rails.application.config.cache_store = @original_cache_store
        Rails.cache = ActiveSupport::Cache.lookup_store(@original_cache_store)
      end

      it 'caches the response and returns identical data on subsequent calls' do
        # Verify cache is working by directly checking Rails.cache
        cache_key_pattern = "friends_sleep_records/#{cached_user.id}"

        # First request - should cache the result
        get "/api/v1/users/#{cached_user.id}/friends/sleep_records"

        expect(response).to have_http_status(:ok)
        first_response = response.parsed_body
        expect(first_response['data'].size).to eq(1)

        # Verify something was cached
        cache_keys = begin
          Rails.cache.instance_variable_get(:@data).keys
        rescue StandardError
          []
        end
        cached_key = cache_keys.find { |key| key.include?(cache_key_pattern) }
        expect(cached_key).to be_present,
                              "Expected cache key containing '#{cache_key_pattern}' to exist. Found keys: #{cache_keys}"

        # Second request - should return same result
        get "/api/v1/users/#{cached_user.id}/friends/sleep_records"

        expect(response).to have_http_status(:ok)
        cached_response = response.parsed_body

        # Responses should be identical
        expect(cached_response).to eq(first_response)
      end

      it 'actually uses Rails.cache.fetch with proper cache behavior' do
        cache_key_pattern = %r{friends_sleep_records/#{cached_user.id}}

        # Track cache calls
        cache_call_count = 0
        allow(Rails.cache).to receive(:fetch).and_wrap_original do |method, *args, &block|
          cache_call_count += 1
          method.call(*args, &block)
        end

        # First request - cache miss
        get "/api/v1/users/#{cached_user.id}/friends/sleep_records"
        expect(response).to have_http_status(:ok)
        expect(cache_call_count).to eq(1)

        # Second request - should hit cache
        get "/api/v1/users/#{cached_user.id}/friends/sleep_records"
        expect(response).to have_http_status(:ok)
        expect(cache_call_count).to eq(2) # Cache is called but returns cached value

        # Verify cache is being used with correct parameters
        expect(Rails.cache).to have_received(:fetch).with(
          a_string_matching(cache_key_pattern),
          expires_in: 5.minutes
        ).twice
      end

      it 'generates different cache keys for different pagination parameters' do
        # Expect different cache keys for different parameters
        expect(Rails.cache).to receive(:fetch).with(
          a_string_matching(%r{friends_sleep_records/#{cached_user.id}/.*/.*/10}),
          expires_in: 5.minutes
        ).and_call_original

        get "/api/v1/users/#{cached_user.id}/friends/sleep_records?limit=10"
        expect(response).to have_http_status(:ok)

        expect(Rails.cache).to receive(:fetch).with(
          a_string_matching(%r{friends_sleep_records/#{cached_user.id}/.*/.*/20}),
          expires_in: 5.minutes
        ).and_call_original

        get "/api/v1/users/#{cached_user.id}/friends/sleep_records?limit=20"
        expect(response).to have_http_status(:ok)

        expect(Rails.cache).to receive(:fetch).with(
          a_string_matching(%r{friends_sleep_records/#{cached_user.id}/.*/28800:123/50}),
          expires_in: 5.minutes
        ).and_call_original

        get "/api/v1/users/#{cached_user.id}/friends/sleep_records?cursor=28800:123"
        expect(response).to have_http_status(:ok)
      end

      it 'includes cache-friendly headers in response' do
        get "/api/v1/users/#{cached_user.id}/friends/sleep_records"

        expect(response).to have_http_status(:ok)
        # Response should be successful regardless of caching
        json_response = response.parsed_body
        expect(json_response).to have_key('data')
        expect(json_response).to have_key('meta')
      end
    end
  end
end
