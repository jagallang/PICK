class CreateChannelCategories < ActiveRecord::Migration[8.0]
  def change
    create_table :channel_categories do |t|
      t.references :channel, null: false, foreign_key: true
      t.references :category, null: false, foreign_key: true

      t.timestamps
    end
  end
end
