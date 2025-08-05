# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FriendsSleepService do
  let(:user) { User.create!(name: 'John') }
  let(:friend1) { User.create!(name: 'Alice') }
  let(:friend2) { User.create!(name: 'Bob') }
  let(:non_friend) { User.create!(name: 'Charlie') }
  let(:service) { described_class.new(user.id) }

  before do
    # User follows friend1 and friend2, but not non_friend
    user.following << friend1
    user.following << friend2
  end

  describe '#friends_sleep_records' do
    let!(:friend1_record_long) do
      friend1.sleep_records.create!(
        clock_in_time: 3.days.ago,
        clock_out_time: 3.days.ago + 10.hours,
        created_at: 3.days.ago
      )
    end

    let!(:friend1_record_short) do
      friend1.sleep_records.create!(
        clock_in_time: 2.days.ago,
        clock_out_time: 2.days.ago + 6.hours,
        created_at: 2.days.ago
      )
    end

    let!(:friend2_record) do
      friend2.sleep_records.create!(
        clock_in_time: 1.day.ago,
        clock_out_time: 1.day.ago + 8.hours,
        created_at: 1.day.ago
      )
    end

    let!(:non_friend_record) do
      non_friend.sleep_records.create!(
        clock_in_time: 2.days.ago,
        clock_out_time: 2.days.ago + 9.hours,
        created_at: 2.days.ago
      )
    end

    let!(:incomplete_record) do
      friend1.sleep_records.create!(
        clock_in_time: 1.day.ago,
        created_at: 1.day.ago
      )
    end

    let!(:old_record) do
      friend1.sleep_records.create!(
        clock_in_time: 2.weeks.ago,
        clock_out_time: 2.weeks.ago + 8.hours,
        created_at: 2.weeks.ago
      )
    end

    it 'returns only friends sleep records' do
      records = service.friends_sleep_records
      user_ids = records.map(&:user_id).uniq.sort

      expect(user_ids).to contain_exactly(friend1.id, friend2.id)
      expect(user_ids).not_to include(non_friend.id)
    end

    it 'returns only completed records' do
      records = service.friends_sleep_records

      expect(records.map(&:id)).not_to include(incomplete_record.id)
      expect(records.all? { |r| r.clock_out_time.present? }).to be true
    end

    it 'returns only records from past week' do
      records = service.friends_sleep_records

      expect(records.map(&:id)).not_to include(old_record.id)
      expect(records.all? { |r| r.created_at > 1.week.ago }).to be true
    end

    it 'orders records by duration descending' do
      records = service.friends_sleep_records.to_a

      expect(records.first).to eq(friend1_record_long)  # 10 hours
      expect(records.second).to eq(friend2_record)      # 8 hours
      expect(records.third).to eq(friend1_record_short) # 6 hours
    end

    it 'includes user information' do
      records = service.friends_sleep_records

      expect(records.first.user).to eq(friend1)
      expect(records.map(&:user)).to all(be_a(User))
    end
  end

  context 'when user follows no one' do
    let(:lonely_user) { User.create!(name: 'Lonely') }
    let(:lonely_service) { described_class.new(lonely_user.id) }

    it 'returns empty result' do
      records = lonely_service.friends_sleep_records
      expect(records).to be_empty
    end
  end
end
