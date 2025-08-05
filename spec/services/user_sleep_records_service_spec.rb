# frozen_string_literal: true

require 'rails_helper'

RSpec.describe UserSleepRecordsService do
  let(:user) { User.create!(name: 'Test User') }
  let(:service) { described_class.new(user.id) }

  describe '#clock_in_or_out' do
    context 'when user has no active sleep record' do
      it 'creates a new sleep record with clock_in_time and returns all records' do
        result = service.clock_in_or_out

        expect(result).to be_an(ActiveRecord::Relation)
        expect(result.count).to eq(1)
        expect(user.sleep_records.count).to eq(1)

        new_record = result.first
        expect(new_record.clock_in_time).to be_present
        expect(new_record.clock_out_time).to be_nil
      end
    end

    context 'when user has an active sleep record' do
      let!(:active_record) do
        user.sleep_records.create!(clock_in_time: 8.hours.ago)
      end

      it 'updates the active record with clock_out_time and returns all records' do
        result = service.clock_in_or_out

        expect(result).to be_an(ActiveRecord::Relation)
        expect(result.count).to eq(1)
        expect(user.sleep_records.count).to eq(1) # No new records created

        updated_record = result.first
        expect(updated_record.id).to eq(active_record.id)
        expect(updated_record.clock_out_time).to be_present
        expect(updated_record.duration).to be_present
      end
    end

    context 'when user has completed records but no active one' do
      let!(:completed_record) do
        user.sleep_records.create!(
          clock_in_time: 2.days.ago,
          clock_out_time: 2.days.ago + 8.hours
        )
      end

      it 'creates a new sleep record and returns all records' do
        result = service.clock_in_or_out

        expect(result).to be_an(ActiveRecord::Relation)
        expect(result.count).to eq(2) # completed + new record
        expect(user.sleep_records.count).to eq(2)

        # Records should be ordered by created_at (oldest first)
        expect(result.first.id).to eq(completed_record.id)
        expect(result.last.clock_out_time).to be_nil # New record
        expect(result.last.clock_in_time).to be_present
      end
    end
  end

  describe '#paginated_sleep_records' do
    context 'with no sleep records' do
      it 'returns empty results with proper pagination info' do
        result = service.paginated_sleep_records

        expect(result[:records]).to be_empty
        expect(result[:pagination][:total_count]).to eq(0)
        expect(result[:pagination][:total_pages]).to eq(0)
        expect(result[:pagination][:current_page]).to eq(1)
      end
    end

    context 'with sleep records' do
      let!(:old_record) do
        user.sleep_records.create!(
          clock_in_time: 3.days.ago,
          clock_out_time: 3.days.ago + 8.hours,
          created_at: 3.days.ago
        )
      end
      let!(:recent_record) do
        user.sleep_records.create!(
          clock_in_time: 1.day.ago,
          clock_out_time: 1.day.ago + 7.hours,
          created_at: 1.day.ago
        )
      end

      it 'returns records ordered by created_at desc' do
        result = service.paginated_sleep_records

        expect(result[:records].first.id).to eq(recent_record.id)
        expect(result[:records].second.id).to eq(old_record.id)
      end

      it 'includes proper pagination metadata' do
        result = service.paginated_sleep_records

        pagination = result[:pagination]
        expect(pagination[:current_page]).to eq(1)
        expect(pagination[:per_page]).to eq(50)
        expect(pagination[:total_count]).to eq(2)
        expect(pagination[:total_pages]).to eq(1)
        expect(pagination[:next_page]).to be_nil
        expect(pagination[:prev_page]).to be_nil
      end

      context 'with custom pagination params' do
        before do
          # Create additional records to test pagination
          8.times do |i|
            user.sleep_records.create!(
              clock_in_time: (i + 5).days.ago,
              clock_out_time: (i + 5).days.ago + 8.hours,
              created_at: (i + 5).days.ago
            )
          end
        end

        it 'respects per_page parameter' do
          result = service.paginated_sleep_records(per_page: 5)

          expect(result[:records].size).to eq(5)
          expect(result[:pagination][:per_page]).to eq(5)
          expect(result[:pagination][:total_pages]).to eq(2)
        end

        it 'respects page parameter' do
          result = service.paginated_sleep_records(page: 2, per_page: 5)

          expect(result[:records].size).to eq(5)
          expect(result[:pagination][:current_page]).to eq(2)
          expect(result[:pagination][:next_page]).to be_nil
          expect(result[:pagination][:prev_page]).to eq(1)
        end

        it 'caps per_page at 100' do
          result = service.paginated_sleep_records(per_page: 200)

          expect(result[:pagination][:per_page]).to eq(100)
        end

        it 'handles invalid page numbers gracefully' do
          result = service.paginated_sleep_records(page: -1, per_page: 0)

          expect(result[:pagination][:current_page]).to eq(1)
          expect(result[:pagination][:per_page]).to eq(1)
        end
      end
    end

    context 'with non-existent user' do
      let(:service) { described_class.new(999_999) }

      it 'raises ActiveRecord::RecordNotFound' do
        expect do
          service.paginated_sleep_records
        end.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end
end
