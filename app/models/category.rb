class Category < ApplicationRecord
  # Associations
  has_many :channel_categories, dependent: :destroy
  has_many :channels, through: :channel_categories

  # Validations
  validates :name, presence: true, uniqueness: true
  validates :slug, uniqueness: true, allow_blank: true

  # Callbacks
  before_validation :generate_slug

  # Scopes
  scope :alphabetical, -> { order(name: :asc) }
  scope :with_channels, -> { joins(:channels).distinct }
  scope :popular, -> { left_joins(:channel_categories).group(:id).order('COUNT(channel_categories.id) DESC') }

  # Helper methods
  def channel_count
    channels.count
  end

  def approved_channels
    channels.approved
  end

  def approved_channel_count
    approved_channels.count
  end

  def to_param
    slug
  end

  def display_name
    name
  end

  def has_channels?
    channel_count > 0
  end

  private

  def generate_slug
    if name.present?
      self.slug = name.parameterize if slug.blank?
    end
  end
end
