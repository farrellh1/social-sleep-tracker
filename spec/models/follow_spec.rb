# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Follow, type: :model do
  let(:user1) { User.create!(name: 'John') }
  let(:user2) { User.create!(name: 'Jane') }

  describe 'validations' do
    it 'prevents duplicate follows' do
      described_class.create!(follower: user1, followee: user2)
      duplicate_follow = described_class.new(follower: user1, followee: user2)

      expect(duplicate_follow).not_to be_valid
      expect(duplicate_follow.errors[:follower_id]).to include('has already been taken')
    end

    it 'prevents self-follows' do
      follow = described_class.new(follower: user1, followee: user1)

      expect(follow).not_to be_valid
      expect(follow.errors[:followee]).to include("can't follow yourself")
    end

    it 'is valid with different users' do
      follow = described_class.new(follower: user1, followee: user2)
      expect(follow).to be_valid
    end
  end

  describe 'associations' do
    let(:follow) { described_class.create!(follower: user1, followee: user2) }

    it 'belongs to follower' do
      expect(follow.follower).to eq(user1)
    end

    it 'belongs to followee' do
      expect(follow.followee).to eq(user2)
    end
  end
end
