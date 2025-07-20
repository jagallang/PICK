class CreateWatchHistories < ActiveRecord::Migration[8.0]
  def change
    create_table :watch_histories do |t|
      t.references :child, null: false, foreign_key: true
      t.string :youtube_video_id
      t.string :video_title
      t.string :channel_id
      t.string :channel_name
      t.integer :duration
      t.datetime :watched_at
      t.string :category
      t.string :thumbnail_url

      t.timestamps
    end
  end
end
