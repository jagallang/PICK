class AddCategoryToCommunityPosts < ActiveRecord::Migration[8.0]
  def change
    add_column :community_posts, :category, :string
  end
end
