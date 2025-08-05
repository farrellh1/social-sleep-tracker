# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'validations' do
    it 'requires a name' do
      user = described_class.new(name: nil)
      expect(user).not_to be_valid
      expect(user.errors[:name]).to include("can't be blank")
    end

    it 'is valid with a name' do
      user = described_class.new(name: 'John Doe')
      expect(user).to be_valid
    end
  end

  describe 'associations' do
    let(:user) { described_class.create!(name: 'John') }
    let(:other_user) { described_class.create!(name: 'Jane') }

    it 'has many sleep records' do
      expect(user).to respond_to(:sleep_records)
    end

    it 'can follow other users' do
      user.following << other_user
      expect(user.following).to include(other_user)
      expect(other_user.followers).to include(user)
    end

    it 'destroys associated records when deleted' do
      user.sleep_records.create!(clock_in_time: Time.current)
      user.following_relationships.create!(followee: other_user)

      expect { user.destroy }.to change(SleepRecord, :count).by(-1)
                             .and change(Follow, :count).by(-1)
    end
  end
end
