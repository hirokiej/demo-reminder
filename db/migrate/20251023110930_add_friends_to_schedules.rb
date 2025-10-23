class AddFriendsToSchedules < ActiveRecord::Migration[8.0]
  def change
    add_reference :schedules, :friend, null: false, foreign_key: true
  end
end
