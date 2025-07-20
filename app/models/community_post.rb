class CommunityPost < ApplicationRecord
  include PgSearch::Model
  
  # Search
  pg_search_scope :search_by_title_and_content,
                  against: [:title, :content],
                  using: {
                    tsearch: { prefix: true, dictionary: "simple" }
                  }

  # Enums
  enum :post_type, { question: 0, discussion: 1, recommendation: 2, review: 3, announcement: 4 }
  enum :status, { draft: 0, published: 1, closed: 2, hidden: 3 }

  # Associations
  belongs_to :user
  belongs_to :channel, optional: true
  has_many :comments, dependent: :destroy

  # Validations
  validates :title, presence: true, length: { minimum: 5, maximum: 200 }
  validates :content, presence: true, length: { minimum: 10 }
  validates :post_type, presence: true
  validates :status, presence: true
  validates :category, inclusion: { in: %w[question recommendation tip experience discussion], allow_blank: true }

  # Callbacks
  before_create :set_default_values

  # Scopes
  scope :published, -> { where(status: 'published') }
  scope :recent, -> { order(created_at: :desc) }
  scope :popular, -> { order(views_count: :desc) }
  scope :active, -> { published.where.not(status: 'closed') }
  scope :questions, -> { where(post_type: 'question') }
  scope :discussions, -> { where(post_type: 'discussion') }
  scope :recommendations, -> { where(post_type: 'recommendation') }
  scope :with_comments, -> { joins(:comments).distinct }

  # Helper methods
  def increment_views!
    increment!(:views_count)
  end

  def comment_count
    comments.count
  end

  def has_comments?
    comments.exists?
  end

  def is_active?
    published? && !closed?
  end

  def can_be_edited_by?(user)
    self.user == user && (draft? || (published? && created_at > 1.hour.ago))
  end

  def display_status
    I18n.t("community_posts.status.#{status}")
  end

  def display_type
    I18n.t("community_posts.post_type.#{post_type}")
  end

  def excerpt(length = 150)
    content.truncate(length)
  end

  private

  def set_default_values
    self.views_count ||= 0
    self.status ||= 'published'
  end
end
