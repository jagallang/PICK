class CreateAllowedChannels < ActiveRecord::Migration[8.0]
  def change
    create_table :allowed_channels do |t|
      t.references :child, null: false, foreign_key: true
      t.references :channel, null: false, foreign_key: true
      t.string :channel_youtube_id
      t.text :reason
      t.references :added_by, polymorphic: true, null: false

      t.timestamps
    end
  end
end
