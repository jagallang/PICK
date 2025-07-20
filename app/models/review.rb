class Review < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :channel

  # Validations
  validates :rating, presence: true, inclusion: { in: 1..5 }
  validates :content, presence: true, length: { minimum: 10, maximum: 1000 }
  validates :educational_score, inclusion: { in: 1..5 }, allow_nil: true
  validates :safety_score, inclusion: { in: 1..5 }, allow_nil: true
  validates :engagement_score, inclusion: { in: 1..5 }, allow_nil: true
  validates :user_id, uniqueness: { scope: :channel_id, message: "has already reviewed this channel" }

  # Scopes
  scope :recent, -> { order(created_at: :desc) }
  scope :high_rated, -> { where(rating: 4..5) }
  scope :low_rated, -> { where(rating: 1..2) }
  scope :with_detailed_scores, -> { where.not(educational_score: nil, safety_score: nil, engagement_score: nil) }

  # Callbacks
  after_create :update_channel_analysis
  after_update :update_channel_analysis
  after_destroy :update_channel_analysis

  # Helper methods
  def overall_score
    scores = [educational_score, safety_score, engagement_score].compact
    return nil if scores.empty?
    (scores.sum.to_f / scores.size).round(1)
  end

  def has_detailed_scores?
    educational_score.present? && safety_score.present? && engagement_score.present?
  end

  def helpful_count
    # Placeholder for future feature
    0
  end

  def display_rating
    "★" * rating + "☆" * (5 - rating)
  end

  private

  def update_channel_analysis
    # Trigger channel analysis update when reviews change
    channel.channel_analysis&.touch(:last_analyzed_at)
  end
end
