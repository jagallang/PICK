class CreateCommunityPosts < ActiveRecord::Migration[8.0]
  def change
    create_table :community_posts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title
      t.text :content
      t.integer :post_type
      t.integer :status
      t.integer :views_count, default: 0
      t.integer :comments_count, default: 0

      t.timestamps
    end
  end
end
