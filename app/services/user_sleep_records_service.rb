# frozen_string_literal: true

class UserSleepRecordsService
  def initialize(user_id)
    @user_id = user_id
  end

  def clock_in_or_out
    active_record = user.sleep_records.where(clock_out_time: nil).last

    if active_record
      # Clock out
      active_record.update!(clock_out_time: Time.current)
    else
      # Clock in
      user.sleep_records.create!(clock_in_time: Time.current)
    end

    # Return all clocked-in times, ordered by created time (as per requirement)
    all_sleep_records_ordered_by_created_time
  end

  def all_sleep_records_ordered_by_created_time
    user.sleep_records.order(:created_at)
  end

  def paginated_sleep_records(page: 1, per_page: 50)
    # Normalize pagination params
    page = [page, 1].max
    per_page = per_page.clamp(1, 100)

    records = user.sleep_records
                  .order(created_at: :desc)
                  .limit(per_page)
                  .offset((page - 1) * per_page)

    total_count = user.sleep_records.count
    total_pages = (total_count / per_page.to_f).ceil

    {
      records: records,
      pagination: {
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

  def user
    @user ||= User.find(@user_id)
  end
end
