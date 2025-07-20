class ParentDashboardController < ApplicationController
  before_action :authenticate_user!
  before_action :set_child
  
  def index
    @children = current_user.children
    @total_watch_time = @child.total_watch_time if @child
    @today_watch_time = @child.today_watch_time if @child
    @weekly_stats = weekly_stats if @child
    @favorite_channels = @child.favorite_channels if @child
    @recent_watches = @child.watch_histories.recent.limit(10) if @child
  end

  def child_stats
    redirect_to parent_dashboard_index_path unless @child
    
    @total_watch_time = @child.total_watch_time
    @today_watch_time = @child.today_watch_time
    @weekly_watch_time = @child.weekly_watch_time
    @monthly_watch_time = @child.watch_histories.this_month.sum(:duration)
    
    @watch_by_category = @child.watch_time_by_category
    @daily_pattern = @child.daily_watch_pattern
    @top_channels = @child.watch_histories.top_channels(10)
    @top_videos = @child.watch_histories.recent.limit(20)
    
    @average_daily_time = @child.watch_histories.this_week.average(:duration) || 0
    @watch_count_today = @child.watch_histories.today.count
  end

  def viewing_rules
    redirect_to parent_dashboard_index_path unless @child
    
    @viewing_rules = @child.viewing_rules.order(:priority)
    @rule = ViewingRule.new(child: @child)
  end

  def allowed_channels
    redirect_to parent_dashboard_index_path unless @child
    
    @allowed_channels = @child.allowed_channels.includes(:channel)
    @recommended_channels = Channel.approved.where(language: 'ko').order(subscriber_count: :desc).limit(10)
  end

  def blocked_channels
    redirect_to parent_dashboard_index_path unless @child
    
    @blocked_channels = @child.blocked_channels.includes(:channel)
    @reported_channels = Channel.joins(:reviews)
                                .where(reviews: { rating: 1..2 })
                                .group('channels.id')
                                .having('COUNT(reviews.id) >= 2')
                                .limit(10)
  end
  
  # Channel management actions
  def add_allowed_channel
    return redirect_to parent_dashboard_index_path unless @child
    
    channel_identifier = params[:channel_identifier]
    channel_id = params[:channel_id]
    reason = params[:reason] || ''
    
    if channel_id.present?
      # Adding from existing channel in database
      channel = Channel.find_by(id: channel_id)
      if channel
        youtube_channel_id = channel.youtube_channel_id
        # Update channel info from YouTube API
        update_channel_from_youtube_api(channel)
      else
        redirect_to parent_dashboard_allowed_channels_path(child_id: @child.id), 
                   alert: '채널을 찾을 수 없습니다.'
        return
      end
    elsif channel_identifier.present?
      # Extract YouTube channel ID from URL or use as is
      youtube_channel_id = extract_youtube_channel_id(channel_identifier)
      
      # Try to find or create channel from YouTube API
      channel = find_or_create_channel_from_youtube(youtube_channel_id)
      unless channel
        redirect_to parent_dashboard_allowed_channels_path(child_id: @child.id), 
                   alert: 'YouTube에서 채널을 찾을 수 없습니다.'
        return
      end
    else
      redirect_to parent_dashboard_allowed_channels_path(child_id: @child.id), 
                 alert: '채널 정보를 입력해주세요.'
      return
    end
    
    # Check if already allowed
    if @child.allowed_channels.exists?(channel_youtube_id: youtube_channel_id)
      redirect_to parent_dashboard_allowed_channels_path(child_id: @child.id), 
                 notice: '이미 안전 채널로 등록된 채널입니다.'
      return
    end
    
    # Remove from blocked list if exists
    @child.blocked_channels.where(channel_youtube_id: youtube_channel_id).destroy_all
    
    # Add to allowed list
    allowed_channel = @child.allowed_channels.build(
      channel_youtube_id: youtube_channel_id,
      channel_id: channel_id,
      reason: reason,
      added_by: current_user
    )
    
    if allowed_channel.save
      redirect_to parent_dashboard_allowed_channels_path(child_id: @child.id), 
                 notice: '안전 채널로 등록되었습니다.'
    else
      redirect_to parent_dashboard_allowed_channels_path(child_id: @child.id), 
                 alert: '채널 등록에 실패했습니다.'
    end
  end
  
  def remove_allowed_channel
    return redirect_to parent_dashboard_index_path unless @child
    
    allowed_channel = @child.allowed_channels.find_by(id: params[:id])
    
    if allowed_channel&.destroy
      redirect_to parent_dashboard_allowed_channels_path(child_id: @child.id), 
                 notice: '안전 채널에서 제거되었습니다.'
    else
      redirect_to parent_dashboard_allowed_channels_path(child_id: @child.id), 
                 alert: '채널 제거에 실패했습니다.'
    end
  end
  
  def add_blocked_channel
    return redirect_to parent_dashboard_index_path unless @child
    
    channel_identifier = params[:channel_identifier]
    channel_id = params[:channel_id]
    reason = params[:reason] || ''
    
    if channel_id.present?
      # Adding from existing channel in database
      channel = Channel.find_by(id: channel_id)
      if channel
        youtube_channel_id = channel.youtube_channel_id
        # Update channel info from YouTube API
        update_channel_from_youtube_api(channel)
      else
        redirect_to parent_dashboard_blocked_channels_path(child_id: @child.id), 
                   alert: '채널을 찾을 수 없습니다.'
        return
      end
    elsif channel_identifier.present?
      # Extract YouTube channel ID from URL or use as is
      youtube_channel_id = extract_youtube_channel_id(channel_identifier)
      
      # Try to find or create channel from YouTube API
      channel = find_or_create_channel_from_youtube(youtube_channel_id)
      unless channel
        redirect_to parent_dashboard_blocked_channels_path(child_id: @child.id), 
                   alert: 'YouTube에서 채널을 찾을 수 없습니다.'
        return
      end
    else
      redirect_to parent_dashboard_blocked_channels_path(child_id: @child.id), 
                 alert: '채널 정보를 입력해주세요.'
      return
    end
    
    # Check if already blocked
    if @child.blocked_channels.exists?(channel_youtube_id: youtube_channel_id)
      redirect_to parent_dashboard_blocked_channels_path(child_id: @child.id), 
                 notice: '이미 차단된 채널입니다.'
      return
    end
    
    # Remove from allowed list if exists
    @child.allowed_channels.where(channel_youtube_id: youtube_channel_id).destroy_all
    
    # Add to blocked list
    blocked_channel = @child.blocked_channels.build(
      channel_youtube_id: youtube_channel_id,
      channel_id: channel_id,
      reason: reason,
      added_by: current_user
    )
    
    if blocked_channel.save
      redirect_to parent_dashboard_blocked_channels_path(child_id: @child.id), 
                 notice: '채널이 차단되었습니다.'
    else
      redirect_to parent_dashboard_blocked_channels_path(child_id: @child.id), 
                 alert: '채널 차단에 실패했습니다.'
    end
  end
  
  def remove_blocked_channel
    return redirect_to parent_dashboard_index_path unless @child
    
    blocked_channel = @child.blocked_channels.find_by(id: params[:id])
    
    if blocked_channel&.destroy
      redirect_to parent_dashboard_blocked_channels_path(child_id: @child.id), 
                 notice: '채널 차단이 해제되었습니다.'
    else
      redirect_to parent_dashboard_blocked_channels_path(child_id: @child.id), 
                 alert: '차단 해제에 실패했습니다.'
    end
  end
  
  # API endpoints for Extension
  def channel_filter_list
    return render json: { error: 'No child selected' }, status: 400 unless @child
    
    allowed = @child.allowed_channels.pluck(:channel_youtube_id)
    blocked = @child.blocked_channels.pluck(:channel_youtube_id)
    
    render json: {
      child_id: @child.id,
      child_name: @child.name,
      allowed_channels: allowed,
      blocked_channels: blocked,
      rules: @child.viewing_rules.active.map { |r| 
        { 
          type: r.rule_type, 
          content: r.content, 
          action: r.action 
        }
      }
    }
  end
  
  def report_watch
    return render json: { error: 'No child selected' }, status: 400 unless @child
    
    # Get video info from YouTube API if video_id is provided
    video_id = params[:youtube_video_id] || params[:video_id]
    if video_id.present?
      video_info = get_video_info_from_youtube(video_id)
      if video_info
        # Override params with actual YouTube data
        params[:video_title] = video_info[:title]
        params[:channel_id] = video_info[:channel_id]
        params[:channel_name] = video_info[:channel_title]
        params[:duration] = video_info[:duration]
        params[:thumbnail_url] = video_info[:thumbnail_url]
        params[:category] = determine_category_from_video(video_info)
      end
    end
    
    watch_history = @child.watch_histories.build(watch_params)
    
    if watch_history.save
      render json: { 
        status: 'success', 
        id: watch_history.id,
        video_info: video_info || {}
      }
    else
      render json: { error: watch_history.errors.full_messages }, status: 422
    end
  end
  
  private
  
  def set_child
    if params[:child_id]
      @child = current_user.children.find_by(id: params[:child_id])
    else
      @child = current_user.children.first
    end
  end
  
  def weekly_stats
    return {} unless @child
    
    7.days.ago.to_date.upto(Date.current).map do |date|
      duration = @child.watch_histories.where(watched_at: date.all_day).sum(:duration)
      [date.strftime('%m/%d'), duration / 60] # 분 단위로 변환
    end.to_h
  end
  
  def watch_params
    params.require(:watch_history).permit(
      :youtube_video_id, :video_title, :channel_id, 
      :channel_name, :duration, :category, :thumbnail_url
    )
  end
  
  def extract_youtube_channel_id(identifier)
    # Handle different YouTube URL formats
    if identifier.include?('youtube.com')
      # Extract from various YouTube URL formats
      if identifier.include?('/@')
        # New format: https://youtube.com/@channelname
        identifier.split('/@').last.split('?').first
      elsif identifier.include?('/channel/')
        # Channel ID format: https://youtube.com/channel/UCxxxxxx
        identifier.split('/channel/').last.split('?').first
      elsif identifier.include?('/c/')
        # Custom URL format: https://youtube.com/c/channelname
        identifier.split('/c/').last.split('?').first
      elsif identifier.include?('/user/')
        # Old user format: https://youtube.com/user/username
        identifier.split('/user/').last.split('?').first
      else
        # Fallback: assume it's already the channel identifier
        identifier.split('/').last.split('?').first
      end
    else
      # Assume it's already a channel ID or handle
      identifier.strip
    end
  end
  
  def find_or_create_channel_from_youtube(channel_identifier)
    begin
      youtube_service = YoutubeApiService.new
      
      # If it's not a channel ID (doesn't start with UC), search for it
      if !channel_identifier.start_with?('UC')
        search_results = youtube_service.search_channels(channel_identifier, 1)
        return nil unless search_results.any?
        channel_identifier = search_results.first[:channel_id]
      end
      
      # Get channel info from YouTube
      channel_info = youtube_service.get_channel_info(channel_identifier)
      return nil unless channel_info
      
      # Find or create channel in database
      channel = Channel.find_or_create_by(youtube_channel_id: channel_info[:channel_id]) do |c|
        c.name = channel_info[:title]
        c.description = channel_info[:description]&.truncate(500)
        c.thumbnail_url = channel_info[:thumbnail_url]
        c.subscriber_count = channel_info[:subscriber_count]
        c.video_count = channel_info[:video_count]
        c.language = channel_info[:language]
        c.status = 'pending' # New channels need approval
        c.target_age_min = 2
        c.target_age_max = 12
      end
      
      # Update existing channel if found
      if channel.persisted? && !channel.new_record?
        update_channel_from_youtube_api(channel)
      end
      
      channel
    rescue => e
      Rails.logger.error "Error fetching channel from YouTube: #{e.message}"
      nil
    end
  end
  
  def update_channel_from_youtube_api(channel)
    begin
      youtube_service = YoutubeApiService.new
      channel_info = youtube_service.get_channel_info(channel.youtube_channel_id)
      
      if channel_info
        channel.update!(
          name: channel_info[:title],
          description: channel_info[:description]&.truncate(500),
          thumbnail_url: channel_info[:thumbnail_url],
          subscriber_count: channel_info[:subscriber_count],
          video_count: channel_info[:video_count],
          language: channel_info[:language]
        )
        Rails.logger.info "Updated channel #{channel.name} from YouTube API"
      end
    rescue => e
      Rails.logger.error "Error updating channel from YouTube API: #{e.message}"
    end
  end
  
  def get_video_info_from_youtube(video_id)
    begin
      youtube_service = YoutubeApiService.new
      video_info = youtube_service.get_video_info(video_id)
      return nil unless video_info
      
      {
        title: video_info[:title],
        channel_id: video_info[:channel_id],
        channel_title: video_info[:channel_title],
        duration: video_info[:duration],
        thumbnail_url: video_info[:thumbnail_url],
        description: video_info[:description],
        published_at: video_info[:published_at]
      }
    rescue => e
      Rails.logger.error "Error fetching video info from YouTube: #{e.message}"
      nil
    end
  end
  
  def determine_category_from_video(video_info)
    # Simple category determination based on keywords
    title = video_info[:title]&.downcase || ''
    description = video_info[:description]&.downcase || ''
    
    educational_keywords = ['교육', '배우', '학습', '공부', '수학', '영어', '과학', '읽기', '쓰기']
    entertainment_keywords = ['놀이', '게임', '재미', '웃음', '장난감', '만화', '애니메이션']
    music_keywords = ['노래', '음악', '동요', '뮤직', '가요', '피아노', '악기']
    
    content = "#{title} #{description}"
    
    if educational_keywords.any? { |keyword| content.include?(keyword) }
      '교육'
    elsif music_keywords.any? { |keyword| content.include?(keyword) }
      '음악'
    elsif entertainment_keywords.any? { |keyword| content.include?(keyword) }
      '오락'
    else
      '기타'
    end
  end
  
  # API endpoints for Chrome Extension
  
  # Get channel filter lists
  def api_channel_filter_list
    return render json: { error: 'Child not found' }, status: 404 unless @child
    
    allowed_channels = @child.allowed_channels.pluck(:channel_youtube_id)
    blocked_channels = @child.blocked_channels.pluck(:channel_youtube_id)
    
    # Get recommended channels (channels with 5-star reviews from parents)
    recommended_channels = Channel.joins(:reviews)
                                 .where(reviews: { rating: 5, user_id: current_user.id })
                                 .pluck(:youtube_channel_id)
    
    # Get recommended videos
    recommended_videos = get_recommended_videos_for_api(recommended_channels)
    
    render json: {
      allowed_channels: allowed_channels,
      blocked_channels: blocked_channels,
      recommended_channels: recommended_channels,
      recommended_videos: recommended_videos
    }
  end
  
  # Get recommended content
  def api_recommended_content
    return render json: { error: 'Child not found' }, status: 404 unless @child
    
    # Get recommended channels
    recommended_channels = Channel.joins(:reviews)
                                 .where(reviews: { rating: 5, user_id: current_user.id })
                                 .pluck(:youtube_channel_id)
    
    # Get videos from recommended channels
    videos = get_recommended_videos_for_api(recommended_channels, limit: 10)
    
    render json: {
      videos: videos
    }
  end
  
  # Check if channel is allowed
  def api_check_channel
    return render json: { error: 'Child not found' }, status: 404 unless @child
    
    channel_id = params[:channel_id]
    
    # Check if blocked
    if @child.blocked_channels.exists?(channel_youtube_id: channel_id)
      return render json: { allowed: false, reason: 'blocked' }
    end
    
    # Check if in allowed list
    if @child.allowed_channels.exists?(channel_youtube_id: channel_id)
      return render json: { allowed: true }
    end
    
    # If whitelist mode and not in allowed list
    if @child.allowed_channels.any?
      return render json: { allowed: false, reason: 'not_whitelisted' }
    end
    
    # Default: allowed if not blocked and no whitelist
    render json: { allowed: true }
  end
  
  # Handle approval requests
  def api_approval_request
    return render json: { error: 'Child not found' }, status: 404 unless @child
    
    # Log approval request
    Rails.logger.info "Approval request: Child #{@child.name} wants to watch video #{params[:video_id]} from channel #{params[:channel_id]}"
    
    # Here you could:
    # - Send email notification to parent
    # - Create an ApprovalRequest record
    # - Send push notification
    
    render json: { status: 'request_sent' }
  end
  
  # Report watching activity
  def api_report_watch
    return render json: { error: 'Child not found' }, status: 404 unless @child
    
    # Create watch history record
    watch_history = @child.watch_histories.build(
      youtube_video_id: params[:video_id],
      channel_id: params[:channel_id],
      watched_at: Time.current
    )
    
    if watch_history.save
      render json: { status: 'success' }
    else
      render json: { error: 'Failed to record watch history' }, status: 422
    end
  end
  
  private
  
  def get_recommended_videos_for_api(channel_ids, limit: 5)
    return [] if channel_ids.empty?
    
    # Get recent videos from recommended channels
    videos = []
    
    begin
      youtube_service = YoutubeApiService.new
      
      channel_ids.each do |channel_id|
        channel_videos = youtube_service.get_channel_videos(channel_id, max_results: 2)
        
        channel_videos.each do |video|
          videos << {
            video_id: video[:video_id],
            title: video[:title],
            thumbnail: video[:thumbnail_url],
            channel_name: video[:channel_title],
            channel_id: channel_id
          }
        end
        
        break if videos.size >= limit
      end
    rescue => e
      Rails.logger.error "Error fetching recommended videos: #{e.message}"
    end
    
    videos.first(limit)
  end
end
