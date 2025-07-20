class AddDailyLimitToViewingRules < ActiveRecord::Migration[8.0]
  def change
    add_column :viewing_rules, :daily_limit, :integer, default: 120
    add_column :viewing_rules, :notifications_enabled, :boolean, default: true
    add_column :viewing_rules, :strict_mode, :boolean, default: false
    add_column :viewing_rules, :allowed_time_start, :time
    add_column :viewing_rules, :allowed_time_end, :time
  end
end
