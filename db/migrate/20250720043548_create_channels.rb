class CreateChannels < ActiveRecord::Migration[8.0]
  def change
    create_table :channels do |t|
      t.string :youtube_channel_id
      t.string :name
      t.text :description
      t.integer :subscriber_count
      t.integer :video_count
      t.string :language
      t.string :thumbnail_url
      t.integer :status

      t.timestamps
    end
    add_index :channels, :youtube_channel_id, unique: true
  end
end
