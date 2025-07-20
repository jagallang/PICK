class ChannelAnalysis < ApplicationRecord
  # Associations
  belongs_to :channel

  # Validations
  validates :channel_id, uniqueness: true
  validates :educational_score, numericality: { in: 0..100 }, allow_nil: true
  validates :safety_score, numericality: { in: 0..100 }, allow_nil: true
  validates :engagement_score, numericality: { in: 0..100 }, allow_nil: true

  # Callbacks
  before_save :calculate_overall_score
  after_save :update_channel_cached_scores

  # Scopes
  scope :recent, -> { order(last_analyzed_at: :desc) }
  scope :needs_update, -> { where('last_analyzed_at < ? OR last_analyzed_at IS NULL', 1.month.ago) }
  scope :high_quality, -> { where('educational_score > ? AND safety_score > ?', 80, 90) }

  # Helper methods
  def overall_score
    scores = [educational_score, safety_score, engagement_score].compact
    return 0 if scores.empty?
    (scores.sum / scores.size.to_f).round(1)
  end

  def score_level(score)
    return "unknown" if score.nil?
    
    case score
    when 90..100
      "excellent"
    when 80..89
      "very_good"
    when 70..79
      "good"
    when 60..69
      "fair"
    else
      "needs_improvement"
    end
  end

  def educational_level
    score_level(educational_score)
  end

  def safety_level
    score_level(safety_score)
  end

  def engagement_level
    score_level(engagement_score)
  end

  def age_range
    return "Unknown" unless age_appropriateness.present?
    age_appropriateness
  end

  def is_safe_for_kids?
    safety_score.present? && safety_score >= 85
  end

  def is_educational?
    educational_score.present? && educational_score >= 70
  end

  def needs_reanalysis?
    last_analyzed_at.nil? || last_analyzed_at < 1.month.ago
  end

  def analysis_age_in_days
    return nil unless last_analyzed_at.present?
    ((Time.current - last_analyzed_at) / 1.day).floor
  end

  def get_analysis_data(key)
    return nil unless analysis_data.present?
    analysis_data[key.to_s]
  end

  def set_analysis_data(key, value)
    self.analysis_data ||= {}
    self.analysis_data[key.to_s] = value
  end

  private

  def calculate_overall_score
    # This could be a weighted average or more complex calculation
    scores = {
      educational: educational_score.to_f * 0.4,
      safety: safety_score.to_f * 0.4,
      engagement: engagement_score.to_f * 0.2
    }.compact

    unless scores.empty?
      set_analysis_data('overall_score', scores.values.sum.round(1))
    end
  end

  def update_channel_cached_scores
    # Update denormalized scores on the channel for faster access
    # This is a placeholder - actual implementation would depend on channel model
  end
end
