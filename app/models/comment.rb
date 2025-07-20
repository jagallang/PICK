class Comment < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :community_post, counter_cache: true

  # Validations
  validates :content, presence: true, length: { minimum: 2, maximum: 1000 }

  # Scopes
  scope :recent, -> { order(created_at: :desc) }
  scope :oldest_first, -> { order(created_at: :asc) }

  # Callbacks
  after_create :notify_post_author
  after_destroy :update_post_activity

  # Helper methods
  def author_name
    user.display_name
  end

  def edited?
    updated_at > created_at + 1.minute
  end

  def can_be_edited_by?(user)
    self.user == user && created_at > 15.minutes.ago
  end

  def can_be_deleted_by?(user)
    self.user == user || community_post.user == user
  end

  def display_time
    if created_at > 1.day.ago
      created_at.strftime("%H:%M")
    elsif created_at > 1.year.ago
      created_at.strftime("%m/%d")
    else
      created_at.strftime("%Y/%m/%d")
    end
  end

  private

  def notify_post_author
    # Placeholder for notification logic
    # Could send email or in-app notification to post author
  end

  def update_post_activity
    community_post.touch
  end
end
