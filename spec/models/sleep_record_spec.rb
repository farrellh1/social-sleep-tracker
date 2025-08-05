# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SleepRecord, type: :model do
  let(:user) { User.create!(name: 'John') }

  describe 'validations' do
    it 'requires clock_in_time' do
      record = described_class.new(user: user, clock_in_time: nil)
      expect(record).not_to be_valid
      expect(record.errors[:clock_in_time]).to include("can't be blank")
    end

    it 'requires clock_out_time to be after clock_in_time' do
      clock_in = Time.current
      record = described_class.new(
        user: user,
        clock_in_time: clock_in,
        clock_out_time: clock_in - 1.hour
      )
      expect(record).not_to be_valid
      expect(record.errors[:clock_out_time]).to include('must be after clock in time')
    end

    it 'is valid with proper times' do
      record = described_class.new(
        user: user,
        clock_in_time: 8.hours.ago,
        clock_out_time: Time.current
      )
      expect(record).to be_valid
    end
  end

  describe 'duration calculation' do
    it 'calculates duration when both times are present' do
      clock_in = 8.hours.ago
      clock_out = Time.current

      record = described_class.create!(
        user: user,
        clock_in_time: clock_in,
        clock_out_time: clock_out
      )

      expect(record.duration).to eq((clock_out - clock_in).to_i)
    end

    it 'has no duration when clock_out_time is nil' do
      record = described_class.create!(
        user: user,
        clock_in_time: Time.current
      )

      expect(record.duration).to be_nil
    end
  end

  describe 'scopes' do
    let!(:completed_record) do
      described_class.create!(
        user: user,
        clock_in_time: 2.days.ago,
        clock_out_time: 2.days.ago + 8.hours
      )
    end

    let!(:incomplete_record) do
      described_class.create!(
        user: user,
        clock_in_time: 1.day.ago
      )
    end

    let!(:old_record) do
      described_class.create!(
        user: user,
        clock_in_time: 2.weeks.ago,
        clock_out_time: 2.weeks.ago + 7.hours
      )
    end

    it 'filters completed records' do
      expect(described_class.completed).to include(completed_record, old_record)
      expect(described_class.completed).not_to include(incomplete_record)
    end

    it 'filters records from past week' do
      expect(described_class.past_week).to include(completed_record, incomplete_record)
      expect(described_class.past_week).not_to include(old_record)
    end

    it 'orders by duration descending' do
      long_record = described_class.create!(
        user: user,
        clock_in_time: 3.days.ago,
        clock_out_time: 3.days.ago + 10.hours
      )

      ordered = described_class.completed.ordered_by_duration
      expect(ordered.first).to eq(long_record)
    end
  end
end
