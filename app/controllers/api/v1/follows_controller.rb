# frozen_string_literal: true

module Api
  module V1
    class FollowsController < ApplicationController
      def create
        follow = Follow.create!(follow_params)
        render json: serialize_follow(follow), status: :created
      rescue ActionController::ParameterMissing => e
        render json: { error: e.message }, status: :unprocessable_content
      end

      def destroy
        follow = Follow.find(params[:id])
        follow.destroy!
        head :no_content
      end

      private

      def follow_params
        params.permit(:follower_id, :followee_id)
      end

      def serialize_follow(follow)
        {
          id: follow.id,
          follower: {
            id: follow.follower.id,
            name: follow.follower.name
          },
          followee: {
            id: follow.followee.id,
            name: follow.followee.name
          },
          created_at: follow.created_at
        }
      end
    end
  end
end
