# frozen_string_literal: true

class FriendsSleepService
  def initialize(user_id)
    @user_id = user_id
  end

  def friends_sleep_records
    following_user_ids = Follow.where(follower_id: @user_id).pluck(:followee_id)
    return SleepRecord.none if following_user_ids.empty?

    SleepRecord.where(user_id: following_user_ids)
               .completed
               .past_week
               .ordered_by_duration
  end

  def friends_sleep_records_paginated(cursor: nil, limit: 50)
    base_query = friends_sleep_records.includes(:user)

    # Apply cursor if provided (duration-based cursor for consistent ordering)
    if cursor.present? && cursor.include?(':')
      begin
        # cursor format: "duration_value:id" for stable sorting
        duration_value, record_id = cursor.split(':')
        if duration_value && record_id
          base_query = base_query.where(
            '(duration < ?) OR (duration = ? AND id < ?)',
            duration_value.to_i,
            duration_value.to_i,
            record_id.to_i
          )
        end
      rescue StandardError => e
        # Invalid cursor - ignore and return first page
        Rails.logger.warn "Invalid cursor provided: #{cursor}, error: #{e.message}"
      end
    end

    # Fetch one extra record to check if there are more pages
    records = base_query.limit(limit + 1).to_a
    has_more = records.size > limit

    # Remove the extra record if it exists
    if has_more
      records = records.first(limit)
      last_record = records.last
      next_cursor = "#{last_record.duration}:#{last_record.id}"
    else
      next_cursor = nil
    end

    {
      records: records,
      has_more: has_more,
      next_cursor: next_cursor,
      limit: limit
    }
  end
end
