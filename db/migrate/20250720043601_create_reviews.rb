class CreateReviews < ActiveRecord::Migration[8.0]
  def change
    create_table :reviews do |t|
      t.references :user, null: false, foreign_key: true
      t.references :channel, null: false, foreign_key: true
      t.integer :rating
      t.text :content
      t.integer :educational_score
      t.integer :safety_score
      t.integer :engagement_score

      t.timestamps
    end
  end
end
