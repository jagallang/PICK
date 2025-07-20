class BlockedChannel < ApplicationRecord
  belongs_to :child
  belongs_to :channel, optional: true
  belongs_to :blocked_by, polymorphic: true
  
  # Validations
  validates :channel_youtube_id, presence: true
  validates :child_id, uniqueness: { scope: :channel_youtube_id }
  
  # Scopes
  scope :active, -> { where(enabled: true) }
  scope :by_priority, -> { order(created_at: :desc) }
  
  # Callbacks
  before_validation :set_channel_id_from_youtube_id
  
  # Instance methods
  def channel_info
    return channel if channel.present?
    
    # 채널 정보가 없으면 YouTube ID로 기본 정보 반환
    {
      youtube_channel_id: channel_youtube_id,
      name: channel_youtube_id,
      reason: reason
    }
  end
  
  def blocked_by_user
    blocked_by if blocked_by_type == 'User'
  end
  
  private
  
  def set_channel_id_from_youtube_id
    return unless channel_youtube_id.present? && channel_id.blank?
    
    self.channel = Channel.find_by(youtube_channel_id: channel_youtube_id)
  end
end