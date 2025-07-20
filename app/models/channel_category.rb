class ChannelCategory < ApplicationRecord
  # Associations
  belongs_to :channel
  belongs_to :category

  # Validations
  validates :channel_id, uniqueness: { scope: :category_id, message: "is already in this category" }

  # Scopes
  scope :recent, -> { order(created_at: :desc) }
  scope :for_approved_channels, -> { joins(:channel).where(channels: { status: 'approved' }) }

  # Helper methods
  def display_name
    "#{channel.name} - #{category.name}"
  end
end
