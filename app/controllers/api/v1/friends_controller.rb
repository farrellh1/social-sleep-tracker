# frozen_string_literal: true

module Api
  module V1
    class FriendsController < ApplicationController
      before_action :find_user, only: [:sleep_records]

      def sleep_records
        cursor = params[:cursor]
        limit = pagination_limit
        cache_key = "friends_sleep_records/#{@user.id}/#{@user.updated_at}/#{1.week.ago.to_i}/#{cursor}/#{limit}"

        result = Rails.cache.fetch(cache_key, expires_in: 5.minutes) do
          service = FriendsSleepService.new(@user.id)
          service.friends_sleep_records_paginated(cursor: cursor, limit: limit)
        end

        render json: {
          data: serialize_friends_sleep_records(result[:records]),
          meta: pagination_meta(result)
        }
      end

      private

      def find_user
        @user = User.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: { error: 'User not found' }, status: :not_found
      end

      def pagination_limit
        limit = params[:limit]&.to_i || 50
        [limit, 100].min # Cap at 100 records max
      end

      def pagination_meta(result)
        {
          count: result[:records].size,
          limit: result[:limit],
          has_more: result[:has_more],
          next_cursor: result[:next_cursor]
        }
      end

      def serialize_friends_sleep_records(records)
        records.map do |record|
          {
            id: record.id,
            clock_in_time: record.clock_in_time,
            clock_out_time: record.clock_out_time,
            duration: record.duration,
            created_at: record.created_at,
            user: {
              id: record.user.id,
              name: record.user.name
            }
          }
        end
      end
    end
  end
end
