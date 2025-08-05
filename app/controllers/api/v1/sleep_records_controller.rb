# frozen_string_literal: true

module Api
  module V1
    class SleepRecordsController < ApplicationController
      def index
        service = UserSleepRecordsService.new(params[:user_id])
        result = service.paginated_sleep_records(
          page: params[:page]&.to_i || 1,
          per_page: params[:per_page]&.to_i || 50
        )

        render json: {
          data: serialize_sleep_records(result[:records]),
          meta: result[:pagination]
        }
      rescue ActiveRecord::RecordNotFound
        render json: { error: 'User not found' }, status: :not_found
      end

      def create
        if params[:user_id].blank?
          render json: { error: 'User ID is required' }, status: :unprocessable_content
          return
        end

        service = UserSleepRecordsService.new(params[:user_id])
        all_records = service.clock_in_or_out

        render json: serialize_sleep_records(all_records), status: :created
      rescue ActiveRecord::RecordNotFound
        render json: { error: 'User not found' }, status: :not_found
      end

      private

      def serialize_sleep_record(record)
        {
          id: record.id,
          clock_in_time: record.clock_in_time,
          clock_out_time: record.clock_out_time,
          duration: record.duration,
          created_at: record.created_at
        }
      end

      def serialize_sleep_records(records)
        records.map { |record| serialize_sleep_record(record) }
      end
    end
  end
end
