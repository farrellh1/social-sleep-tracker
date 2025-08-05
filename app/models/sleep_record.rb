# frozen_string_literal: true

class SleepRecord < ApplicationRecord
  belongs_to :user

  validates :clock_in_time, presence: true
  validate :clock_out_after_clock_in, if: :clock_out_time?

  before_save :calculate_duration

  scope :completed, -> { where.not(clock_out_time: nil) }
  scope :past_week, -> { where(clock_in_time: 1.week.ago..Time.current) }
  scope :ordered_by_duration, -> { order(duration: :desc) }

  private

  def calculate_duration
    return unless clock_in_time && clock_out_time

    self.duration = (clock_out_time - clock_in_time).to_i
  end

  def clock_out_after_clock_in
    return unless clock_out_time && clock_in_time

    errors.add(:clock_out_time, 'must be after clock in time') if clock_out_time <= clock_in_time
  end
end
