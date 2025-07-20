class Channel < ApplicationRecord
  include PgSearch::Model
  
  # Enums
  enum :status, { pending: 0, approved: 1, rejected: 2 }

  # Search
  pg_search_scope :search_by_name_and_description,
                  against: [:name, :description],
                  using: {
                    tsearch: { prefix: true, dictionary: "simple" }
                  }

  # Associations
  has_many :videos, dependent: :destroy
  has_many :reviews, dependent: :destroy
  has_many :channel_categories, dependent: :destroy
  has_many :categories, through: :channel_categories
  has_one :channel_analysis, dependent: :destroy

  # Validations
  validates :youtube_channel_id, presence: true, uniqueness: true
  validates :name, presence: true
  validates :language, presence: true

  # Scopes
  scope :approved, -> { where(status: 'approved') }
  scope :korean, -> { where(language: 'ko') }
  scope :english, -> { where(language: 'en') }
  scope :with_analysis, -> { joins(:channel_analysis) }
  scope :by_subscriber_count, -> { order(subscriber_count: :desc) }

  # Methods
  def average_rating
    reviews.average(:rating)&.round(1) || 0
  end

  def total_reviews
    reviews.count
  end

  def has_analysis?
    channel_analysis.present?
  end

  def educational_score
    channel_analysis&.educational_score || 0
  end

  def safety_score
    channel_analysis&.safety_score || 0
  end

  def engagement_score
    channel_analysis&.engagement_score || 0
  end
end
