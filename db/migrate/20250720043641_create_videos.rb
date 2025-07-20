class CreateVideos < ActiveRecord::Migration[8.0]
  def change
    create_table :videos do |t|
      t.references :channel, null: false, foreign_key: true
      t.string :youtube_video_id
      t.string :title
      t.text :description
      t.integer :duration
      t.integer :view_count
      t.datetime :published_at
      t.string :thumbnail_url

      t.timestamps
    end
    add_index :videos, :youtube_video_id, unique: true
  end
end
