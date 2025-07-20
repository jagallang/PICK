class Admin::ChannelsController < ApplicationController
  before_action :ensure_admin
  before_action :set_channel, only: [:show, :edit, :update, :destroy, :approve, :reject, :analyze]

  def index
    @channels = Channel.includes(:categories, :channel_analysis)
                      .order(created_at: :desc)
                      .page(params[:page])
    
    # 필터링
    @channels = @channels.where(status: params[:status]) if params[:status].present?
    @channels = @channels.joins(:categories).where(categories: { id: params[:category_id] }) if params[:category_id].present?
    
    @pending_count = Channel.pending.count
    @approved_count = Channel.approved.count
    @rejected_count = Channel.rejected.count
  end

  def show
    @videos = @channel.videos.order(published_at: :desc).limit(10)
    @reviews = @channel.reviews.includes(:user).order(created_at: :desc).limit(5)
  end

  def new
    @channel = Channel.new
    @categories = Category.all
  end

  def create
    @channel = Channel.new(channel_params)
    @categories = Category.all
    
    if @channel.save
      # YouTube API로 채널 분석 시작
      ChannelAnalysisJob.perform_later(@channel.id)
      redirect_to admin_channel_path(@channel), notice: '채널이 성공적으로 추가되었습니다. 분석이 진행 중입니다.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @categories = Category.all
  end

  def update
    if @channel.update(channel_params)
      redirect_to admin_channel_path(@channel), notice: '채널 정보가 업데이트되었습니다.'
    else
      @categories = Category.all
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @channel.destroy
    redirect_to admin_channels_path, notice: '채널이 삭제되었습니다.'
  end

  def approve
    @channel.update!(status: 'approved')
    redirect_to admin_channels_path, notice: '채널이 승인되었습니다.'
  end

  def reject
    @channel.update!(status: 'rejected')
    redirect_to admin_channels_path, notice: '채널이 거부되었습니다.'
  end

  def analyze
    ChannelAnalysisJob.perform_later(@channel.id)
    redirect_to admin_channel_path(@channel), notice: '채널 분석이 시작되었습니다.'
  end

  def bulk_actions
    channel_ids = params[:channel_ids] || []
    action = params[:bulk_action]
    
    case action
    when 'approve'
      Channel.where(id: channel_ids).update_all(status: 'approved')
      redirect_to admin_channels_path, notice: "#{channel_ids.length}개 채널이 승인되었습니다."
    when 'reject'
      Channel.where(id: channel_ids).update_all(status: 'rejected')
      redirect_to admin_channels_path, notice: "#{channel_ids.length}개 채널이 거부되었습니다."
    when 'analyze'
      channel_ids.each { |id| ChannelAnalysisJob.perform_later(id) }
      redirect_to admin_channels_path, notice: "#{channel_ids.length}개 채널의 분석이 시작되었습니다."
    else
      redirect_to admin_channels_path, alert: '올바른 작업을 선택해주세요.'
    end
  end

  def search_youtube
    query = params[:query]
    if query.present?
      youtube_service = YoutubeService.new
      @search_results = youtube_service.search_educational_channels('all', 'ko')
      
      # 이미 등록된 채널 제외
      existing_channel_ids = Channel.pluck(:youtube_channel_id)
      @search_results = @search_results.reject { |result| existing_channel_ids.include?(result[:channel_id]) }
    else
      @search_results = []
    end
    
    render :search_youtube
  end

  def import_from_youtube
    channel_data = JSON.parse(params[:channel_data])
    youtube_service = YoutubeService.new
    
    # YouTube API에서 상세 정보 가져오기
    detailed_info = youtube_service.fetch_channel_info(channel_data['channel_id'])
    
    if detailed_info
      @channel = Channel.new(
        name: detailed_info[:title],
        description: detailed_info[:description],
        youtube_channel_id: channel_data['channel_id'],
        youtube_url: "https://www.youtube.com/channel/#{channel_data['channel_id']}",
        thumbnail_url: detailed_info[:thumbnail_url],
        subscriber_count: detailed_info[:subscriber_count],
        video_count: detailed_info[:video_count],
        view_count: detailed_info[:view_count],
        language: detailed_info[:default_language] || 'ko',
        status: 'pending'
      )
      
      if @channel.save
        # 분석 작업 시작
        ChannelAnalysisJob.perform_later(@channel.id)
        redirect_to admin_channel_path(@channel), notice: '채널이 성공적으로 가져와졌습니다.'
      else
        redirect_to search_youtube_admin_channels_path, alert: '채널 가져오기에 실패했습니다.'
      end
    else
      redirect_to search_youtube_admin_channels_path, alert: 'YouTube에서 채널 정보를 가져올 수 없습니다.'
    end
  end

  private

  def set_channel
    @channel = Channel.find(params[:id])
  end

  def channel_params
    params.require(:channel).permit(:name, :description, :youtube_channel_id, :youtube_url, 
                                   :thumbnail_url, :language, :age_group, :status,
                                   category_ids: [])
  end

  def ensure_admin
    # 임시로 주석 처리 - 개발 중에는 모든 사용자가 접근 가능
    # redirect_to root_path unless current_user&.admin?
  end
end