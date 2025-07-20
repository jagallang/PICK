class WatchHistory < ApplicationRecord
  belongs_to :child
  
  # Validations
  validates :youtube_video_id, presence: true
  validates :video_title, presence: true
  validates :channel_id, presence: true
  validates :channel_name, presence: true
  validates :duration, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :watched_at, presence: true
  
  # Scopes
  scope :recent, -> { order(watched_at: :desc) }
  scope :today, -> { where(watched_at: Date.current.all_day) }
  scope :this_week, -> { where(watched_at: 1.week.ago..) }
  scope :this_month, -> { where(watched_at: 1.month.ago..) }
  scope :by_channel, ->(channel_id) { where(channel_id: channel_id) }
  scope :by_category, ->(category) { where(category: category) }
  
  # Callbacks
  before_validation :set_watched_at
  
  # Class methods
  def self.total_duration
    sum(:duration)
  end
  
  def self.average_duration
    average(:duration)&.to_i || 0
  end
  
  def self.top_channels(limit = 10)
    group(:channel_id, :channel_name)
      .sum(:duration)
      .sort_by { |_, duration| -duration }
      .first(limit)
      .map { |(id, name), duration| { id: id, name: name, duration: duration } }
  end
  
  def self.top_categories(limit = 5)
    where.not(category: [nil, ''])
      .group(:category)
      .sum(:duration)
      .sort_by { |_, duration| -duration }
      .first(limit)
  end
  
  # Instance methods
  def duration_in_minutes
    duration / 60
  end
  
  def duration_formatted
    hours = duration / 3600
    minutes = (duration % 3600) / 60
    seconds = duration % 60
    
    if hours > 0
      "#{hours}시간 #{minutes}분"
    elsif minutes > 0
      "#{minutes}분 #{seconds}초"
    else
      "#{seconds}초"
    end
  end
  
  def watched_today?
    watched_at >= Date.current.beginning_of_day
  end
  
  private
  
  def set_watched_at
    self.watched_at ||= Time.current
  end
end