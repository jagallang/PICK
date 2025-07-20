class AddAgeFieldsToChannels < ActiveRecord::Migration[8.0]
  def change
    add_column :channels, :target_age_min, :integer
    add_column :channels, :target_age_max, :integer
    add_column :channels, :keywords, :text
    add_column :channels, :last_video_at, :datetime
  end
end
