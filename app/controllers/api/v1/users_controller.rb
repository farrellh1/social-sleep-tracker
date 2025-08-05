# frozen_string_literal: true

module Api
  module V1
    class UsersController < ApplicationController
      def index
        page = [params[:page]&.to_i || 1, 1].max
        per_page = (params[:per_page]&.to_i || 50).clamp(1, 100)

        users = User.order(:name)
                    .limit(per_page)
                    .offset((page - 1) * per_page)

        total_count = User.count
        total_pages = (total_count / per_page.to_f).ceil

        render json: {
          data: serialize_users(users),
          meta: {
            current_page: page,
            per_page: per_page,
            total_pages: total_pages,
            total_count: total_count,
            next_page: page < total_pages ? page + 1 : nil,
            prev_page: page > 1 ? page - 1 : nil
          }
        }
      end

      private

      def serialize_user(user)
        {
          id: user.id,
          name: user.name,
          created_at: user.created_at
        }
      end

      def serialize_users(users)
        users.map { |user| serialize_user(user) }
      end
    end
  end
end
