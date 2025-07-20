class Video < ApplicationRecord
  # Associations
  belongs_to :channel

  # Validations
  validates :youtube_video_id, presence: true, uniqueness: true
  validates :title, presence: true
  validates :duration, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :view_count, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  # Scopes
  scope :recent, -> { order(published_at: :desc) }
  scope :popular, -> { order(view_count: :desc) }
  scope :short_videos, -> { where('duration < ?', 600) } # Less than 10 minutes
  scope :long_videos, -> { where('duration >= ?', 1800) } # 30 minutes or more
  scope :published_between, ->(start_date, end_date) { where(published_at: start_date..end_date) }

  # Helper methods
  def youtube_url
    "https://www.youtube.com/watch?v=#{youtube_video_id}"
  end

  def embed_url
    "https://www.youtube.com/embed/#{youtube_video_id}"
  end

  def duration_formatted
    return "N/A" unless duration.present?
    
    hours = duration / 3600
    minutes = (duration % 3600) / 60
    seconds = duration % 60
    
    if hours > 0
      format("%d:%02d:%02d", hours, minutes, seconds)
    else
      format("%d:%02d", minutes, seconds)
    end
  end

  def view_count_formatted
    return "0" unless view_count.present?
    
    if view_count >= 1_000_000
      "#{(view_count / 1_000_000.0).round(1)}M"
    elsif view_count >= 1_000
      "#{(view_count / 1_000.0).round(1)}K"
    else
      view_count.to_s
    end
  end

  def published_time_ago
    return "Unknown" unless published_at.present?
    
    seconds = Time.current - published_at
    days = seconds / 86400
    
    if days >= 365
      years = (days / 365).floor
      "#{years}년 전"
    elsif days >= 30
      months = (days / 30).floor
      "#{months}개월 전"
    elsif days >= 7
      weeks = (days / 7).floor
      "#{weeks}주 전"
    elsif days >= 1
      "#{days.floor}일 전"
    else
      hours = (seconds / 3600).floor
      if hours >= 1
        "#{hours}시간 전"
      else
        minutes = (seconds / 60).floor
        "#{minutes}분 전"
      end
    end
  end

  def is_recent?
    published_at.present? && published_at > 1.week.ago
  end

  def is_popular?
    view_count.present? && view_count > 10_000
  end
end
