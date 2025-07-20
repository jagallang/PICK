class KidsAppController < ApplicationController
  # before_action :authenticate_user! # 임시 비활성화
  before_action :set_child
  layout 'kids_app'
  
  # 자녀 보호 메인 대시보드
  def index
    @today_stats = calculate_today_stats
    @recent_activities = get_recent_activities
    @settings = get_current_settings
  end
  
  # 자녀 보호 설정 페이지
  def settings
    @child = current_user.children.find_by(id: params[:child_id]) || current_user.children.first
    @settings = get_current_settings
  end
  
  # 실시간 모니터링 페이지
  def monitor
    @active_sessions = get_active_sessions
    @current_activity = get_current_activity
  end
  
  # 채널 관리 페이지
  def channels
    @allowed_channels = @child&.allowed_channels&.includes(:channel) || []
    @blocked_channels = @child&.blocked_channels&.includes(:channel) || []
    @recent_requests = get_recent_approval_requests
  end
  
  # 시청 통계 페이지
  def stats
    @weekly_stats = calculate_weekly_stats
    @monthly_stats = calculate_monthly_stats
    @top_channels = get_top_channels
    @category_breakdown = get_category_breakdown
  end
  
  # 설정 업데이트 (AJAX)
  def update_settings
    setting_type = params[:setting_type]
    
    case setting_type
    when 'child_mode'
      update_child_mode_setting
    when 'daily_limit'
      update_daily_limit_setting
    when 'notifications'
      update_notification_settings
    else
      render json: { error: 'Unknown setting type' }, status: 400
      return
    end
    
    render json: { success: true }
  end
  
  # 실시간 데이터 API
  def live_data
    data = {
      today_watched: @child&.watch_histories&.today&.sum(:duration) || 0,
      daily_limit: (@child&.viewing_rules&.first&.daily_limit || 120) * 60, # 초 단위
      current_status: get_current_status,
      recent_activities: get_recent_activities(limit: 5),
      active_sessions: get_active_sessions
    }
    
    render json: data
  end
  
  # 채널 차단/허용
  def toggle_channel
    channel_id = params[:channel_id]
    action_type = params[:action_type] # 'allow' or 'block'
    
    return render json: { error: 'Child not found' }, status: 404 unless @child
    
    case action_type
    when 'allow'
      add_allowed_channel(channel_id)
    when 'block'
      add_blocked_channel(channel_id)
    when 'remove_allow'
      remove_allowed_channel(channel_id)
    when 'remove_block'
      remove_blocked_channel(channel_id)
    else
      return render json: { error: 'Invalid action' }, status: 400
    end
    
    render json: { success: true }
  end
  
  private
  
  def set_child
    # 임시로 더미 데이터 사용
    @child = nil
    # @child = current_user.children.find_by(id: params[:child_id]) || current_user.children.first
  end
  
  def calculate_today_stats
    return {} unless @child
    
    today_histories = @child.watch_histories.where(watched_at: Date.current.all_day)
    
    {
      watched_minutes: today_histories.sum(:duration) / 60,
      daily_limit: (@child.viewing_rules.first&.daily_limit || 120),
      videos_watched: today_histories.count,
      unique_channels: today_histories.distinct.count(:channel_id),
      completion_percentage: calculate_completion_percentage
    }
  end
  
  def calculate_completion_percentage
    return 0 unless @child
    
    watched = @child.watch_histories.today.sum(:duration) / 60.0
    limit = @child.viewing_rules.first&.daily_limit || 120
    
    [((watched / limit) * 100).round, 100].min
  end
  
  def get_recent_activities(limit: 10)
    return [] unless @child
    
    activities = []
    
    # 최근 시청 기록
    recent_watches = @child.watch_histories
                          .includes(:channel)
                          .order(watched_at: :desc)
                          .limit(limit)
    
    recent_watches.each do |watch|
      activities << {
        type: 'watch',
        title: watch.video_title || '영상 시청',
        channel: watch.channel_name,
        time: watch.watched_at,
        duration: watch.duration
      }
    end
    
    # 최근 차단/허용 활동
    recent_blocks = @child.blocked_channels
                         .includes(:channel)
                         .order(created_at: :desc)
                         .limit(3)
    
    recent_blocks.each do |block|
      activities << {
        type: 'block',
        title: "#{block.channel&.name || '채널'} 차단",
        channel: block.channel&.name,
        time: block.created_at,
        reason: block.reason
      }
    end
    
    activities.sort_by { |a| a[:time] }.reverse.first(limit)
  end
  
  def get_current_settings
    if @child
      viewing_rule = @child.viewing_rules.first || @child.viewing_rules.build(daily_limit: 120)
      
      {
        child_mode_enabled: true, # Extension에서 관리
        daily_limit: viewing_rule.daily_limit || 120,
        notifications_enabled: viewing_rule.notifications_enabled != false,
        strict_mode: viewing_rule.strict_mode || false,
        allowed_time_start: viewing_rule.allowed_time_start&.strftime('%H:%M'),
        allowed_time_end: viewing_rule.allowed_time_end&.strftime('%H:%M')
      }
    else
      {
        child_mode_enabled: true,
        daily_limit: 120,
        notifications_enabled: true,
        strict_mode: false,
        allowed_time_start: nil,
        allowed_time_end: nil
      }
    end
  end
  
  def get_active_sessions
    # Chrome Extension에서 활성 세션 정보를 가져올 수 있음
    # 여기서는 임시 데이터
    []
  end
  
  def get_current_activity
    return nil unless @child
    
    # 최근 1분 내 활동
    @child.watch_histories
          .where(watched_at: 1.minute.ago..Time.current)
          .order(watched_at: :desc)
          .first
  end
  
  def calculate_weekly_stats
    return {} unless @child
    
    7.days.ago.to_date.upto(Date.current).map do |date|
      duration = @child.watch_histories.where(watched_at: date.all_day).sum(:duration)
      [date.strftime('%m/%d'), duration / 60] # 분 단위
    end.to_h
  end
  
  def calculate_monthly_stats
    return {} unless @child
    
    30.days.ago.to_date.upto(Date.current).group_by_week do |date|
      @child.watch_histories.where(watched_at: date.all_week).sum(:duration) / 60
    end
  end
  
  def get_top_channels
    return [] unless @child
    
    @child.watch_histories
          .where(watched_at: 7.days.ago..Time.current)
          .group(:channel_name)
          .sum(:duration)
          .sort_by { |_, duration| -duration }
          .first(5)
          .map { |name, duration| { name: name, duration: duration / 60 } }
  end
  
  def get_category_breakdown
    return {} unless @child
    
    @child.watch_histories
          .where(watched_at: 7.days.ago..Time.current)
          .group(:category)
          .sum(:duration)
          .transform_values { |duration| duration / 60 }
  end
  
  def update_child_mode_setting
    # Chrome Extension과 연동하여 자녀 모드 토글
    # 여기서는 로그만 기록
    Rails.logger.info "Child mode toggled for user #{current_user.id}"
  end
  
  def update_daily_limit_setting
    return unless @child
    
    new_limit = params[:value].to_i
    
    if new_limit >= 30 && new_limit <= 480
      viewing_rule = @child.viewing_rules.first || @child.viewing_rules.build
      viewing_rule.update!(daily_limit: new_limit)
    else
      render json: { error: 'Invalid limit value' }, status: 400
    end
  end
  
  def update_notification_settings
    return unless @child
    
    viewing_rule = @child.viewing_rules.first || @child.viewing_rules.build
    viewing_rule.update!(notifications_enabled: params[:value] == 'true')
  end
  
  def add_allowed_channel(channel_id)
    # 차단 목록에서 제거
    @child.blocked_channels.where(channel_youtube_id: channel_id).destroy_all
    
    # 허용 목록에 추가
    unless @child.allowed_channels.exists?(channel_youtube_id: channel_id)
      @child.allowed_channels.create!(
        channel_youtube_id: channel_id,
        added_by: current_user
      )
    end
  end
  
  def add_blocked_channel(channel_id)
    # 허용 목록에서 제거
    @child.allowed_channels.where(channel_youtube_id: channel_id).destroy_all
    
    # 차단 목록에 추가
    unless @child.blocked_channels.exists?(channel_youtube_id: channel_id)
      @child.blocked_channels.create!(
        channel_youtube_id: channel_id,
        reason: '부모가 직접 차단',
        added_by: current_user
      )
    end
  end
  
  def remove_allowed_channel(channel_id)
    @child.allowed_channels.where(channel_youtube_id: channel_id).destroy_all
  end
  
  def remove_blocked_channel(channel_id)
    @child.blocked_channels.where(channel_youtube_id: channel_id).destroy_all
  end
  
  def get_current_status
    return 'inactive' unless @child
    
    recent_activity = @child.watch_histories
                           .where(watched_at: 5.minutes.ago..Time.current)
                           .exists?
    
    recent_activity ? 'active' : 'inactive'
  end
  
  def get_recent_approval_requests
    # 승인 요청 로그에서 가져오기 (실제 구현 시 별도 모델 필요)
    []
  end
end