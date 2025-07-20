class Child < ApplicationRecord
  # Enums
  enum :gender, { male: 0, female: 1, other: 2 }

  # Associations
  belongs_to :user
  has_many :watch_histories, dependent: :destroy
  has_many :allowed_channels, dependent: :destroy
  has_many :blocked_channels, dependent: :destroy
  has_many :viewing_rules, dependent: :destroy

  # Validations
  validates :name, presence: true
  validates :birth_date, presence: true
  validates :gender, presence: true

  # Scopes
  scope :by_age, -> { order(birth_date: :desc) }
  scope :boys, -> { where(gender: 'male') }
  scope :girls, -> { where(gender: 'female') }

  # Helper methods
  def age
    return 0 unless birth_date.present?
    ((Date.current - birth_date) / 365.25).floor
  end

  def age_in_months
    return 0 unless birth_date.present?
    ((Date.current - birth_date) / 30.44).floor
  end

  def age_group
    case age
    when 0..2
      "toddler"
    when 3..5
      "preschooler"
    when 6..8
      "early_elementary"
    when 9..12
      "late_elementary"
    else
      "teen"
    end
  end

  def display_name
    "#{name} (#{age}세)"
  end
  
  # 시청 통계 메서드들
  def total_watch_time
    watch_histories.sum(:duration)
  end
  
  def today_watch_time
    watch_histories.where(watched_at: Date.current.all_day).sum(:duration)
  end
  
  def weekly_watch_time
    watch_histories.where(watched_at: 1.week.ago..).sum(:duration)
  end
  
  def favorite_channels
    watch_histories.group(:channel_name, :channel_id)
                  .count
                  .sort_by { |_, count| -count }
                  .first(5)
  end
  
  def is_channel_allowed?(channel_id)
    allowed_channels.exists?(channel_youtube_id: channel_id)
  end
  
  def is_channel_blocked?(channel_id)
    blocked_channels.exists?(channel_youtube_id: channel_id)
  end
  
  def watch_time_by_category
    watch_histories.group(:category).sum(:duration)
  end
  
  def daily_watch_pattern
    watch_histories.where(watched_at: 7.days.ago..)
                  .group_by_day(:watched_at)
                  .sum(:duration)
  end
end
