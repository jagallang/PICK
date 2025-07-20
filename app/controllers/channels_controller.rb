class ChannelsController < ApplicationController
  before_action :set_channel, only: [:show, :videos, :analysis]
  before_action :authenticate_user!, except: [:index, :show, :search]

  def index
    @channels = Channel.approved.includes(:categories, :channel_analysis)
    
    # 카테고리 필터링
    if params[:category_id].present?
      @channels = @channels.joins(:categories).where(categories: { id: params[:category_id] })
    end
    
    # 언어 필터링
    if params[:language].present?
      @channels = @channels.where(language: params[:language])
    end
    
    # 연령별 필터링
    if params[:age_group].present?
      @channels = @channels.where("target_age_min <= ? AND target_age_max >= ?", 
                                 params[:age_group], params[:age_group])
    end
    
    # 정렬
    case params[:sort]
    when 'popular'
      @channels = @channels.order(subscriber_count: :desc)
    when 'newest'
      @channels = @channels.order(created_at: :desc)
    when 'rating'
      @channels = @channels.joins(:channel_analysis).order('channel_analyses.educational_score DESC NULLS LAST')
    else
      @channels = @channels.order(:name)
    end
    
    @channels = @channels.page(params[:page])
    @categories = Category.all
  end

  def show
    @reviews = @channel.reviews.includes(:user).recent.limit(10)
    @analysis = @channel.channel_analysis
    @latest_videos = @channel.videos.order(published_at: :desc).limit(6)
    @user_review = current_user&.reviews&.find_by(channel: @channel)
  end

  def search
    @query = params[:q]&.strip
    @channels = Channel.approved
    
    if @query.present?
      @channels = @channels.where(
        "name ILIKE ? OR description ILIKE ? OR keywords ILIKE ?",
        "%#{@query}%", "%#{@query}%", "%#{@query}%"
      )
    end
    
    # 동일한 필터링 로직 적용
    if params[:category_id].present?
      @channels = @channels.joins(:categories).where(categories: { id: params[:category_id] })
    end
    
    if params[:language].present?
      @channels = @channels.where(language: params[:language])
    end
    
    @channels = @channels.includes(:categories, :channel_analysis)
                        .order(:name)
                        .page(params[:page])
    
    @categories = Category.all
    render :index
  end

  def videos
    @videos = @channel.videos.order(published_at: :desc).page(params[:page])
  end

  def analysis
    @analysis = @channel.channel_analysis
    @reviews = @channel.reviews.includes(:user).recent
    @score_distribution = @channel.reviews.group(:educational_score).count
  end

  private

  def set_channel
    @channel = Channel.find(params[:id])
  end
end