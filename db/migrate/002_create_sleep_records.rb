# frozen_string_literal: true

class CreateSleepRecords < ActiveRecord::Migration[8.0]
  def change
    create_table :sleep_records do |t|
      t.references :user, null: false, foreign_key: true
      t.datetime :clock_in_time, null: false
      t.datetime :clock_out_time
      t.integer :duration
      t.timestamps
    end

    add_index :sleep_records, %i[user_id created_at]
    add_index :sleep_records, :clock_in_time
    add_index :sleep_records, :duration
    add_index :sleep_records, %i[user_id clock_out_time clock_in_time duration],
              name: 'index_sleep_records_for_friends_query'
  end
end
