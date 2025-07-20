class AddChannelToCommunityPosts < ActiveRecord::Migration[8.0]
  def change
    add_reference :community_posts, :channel, null: true, foreign_key: true
  end
end
