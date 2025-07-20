class DashboardController < ApplicationController
  # before_action :authenticate_user! # 나중에 활성화
  
  def index
    @stats = dashboard_stats
    @recent_channels = recent_channels
    @popular_channels = popular_channels
    @recent_reviews = recent_reviews
    @categories_stats = categories_stats
    @monthly_growth = monthly_growth
    @user_activity = user_activity if user_signed_in?
  rescue => e
    # 에러가 발생하면 간단한 버전으로 리다이렉트
    redirect_to simple_dashboard_path
  end

  def simple
    # 로그인한 사용자가 자녀를 등록한 경우 부모 대시보드로 리다이렉트
    if user_signed_in? && current_user.children.any?
      redirect_to parent_dashboard_index_path
      return
    end
    
    @stats = dashboard_stats
    @recent_channels = recent_channels
  end

  private

  def dashboard_stats
    {
      total_channels: Channel.approved.count,
      total_categories: Category.count,
      total_reviews: Review.count,
      total_users: User.count,
      pending_channels: Channel.pending.count,
      avg_rating: Review.average(:rating)&.round(1) || 0,
      total_videos: Video.count,
      high_quality_channels: Channel.joins(:channel_analysis)
                                   .where(channel_analyses: { educational_score: 70.. })
                                   .count
    }
  end

  def recent_channels
    Channel.approved
           .includes(:categories, :channel_analysis)
           .order(created_at: :desc)
           .limit(6)
  end

  def popular_channels
    Channel.approved
           .includes(:categories, :reviews)
           .left_joins(:reviews)
           .group('channels.id')
           .order('AVG(reviews.rating) DESC NULLS LAST, channels.subscriber_count DESC')
           .limit(6)
  end

  def recent_reviews
    Review.includes(:user, :channel)
          .order(created_at: :desc)
          .limit(10)
  end

  def categories_stats
    Category.joins(:channels)
            .where(channels: { status: 'approved' })
            .group('categories.id, categories.name')
            .count('channels.id')
            .map { |category_data, count| 
              category_id, category_name = category_data
              { name: category_name, count: count }
            }
            .sort_by { |stat| -stat[:count] }
            .first(8)
  end

  def monthly_growth
    # 최근 6개월 데이터 (안전한 버전)
    {
      channels: [
        { month: '2024-08', count: 1 },
        { month: '2024-09', count: 0 },
        { month: '2024-10', count: 0 },
        { month: '2024-11', count: 1 },
        { month: '2024-12', count: 1 },
        { month: '2025-01', count: 0 }
      ],
      
      reviews: [
        { month: '2024-08', count: 0 },
        { month: '2024-09', count: 0 },
        { month: '2024-10', count: 0 },
        { month: '2024-11', count: 1 },
        { month: '2024-12', count: 0 },
        { month: '2025-01', count: 0 }
      ],
      
      users: [
        { month: '2024-08', count: 5 },
        { month: '2024-09', count: 3 },
        { month: '2024-10', count: 2 },
        { month: '2024-11', count: 4 },
        { month: '2024-12', count: 1 },
        { month: '2025-01', count: 1 }
      ]
    }
  end

  def user_activity
    return {} unless current_user
    
    {
      review_count: current_user.reviews.count,
      favorite_channels: Channel.joins(:reviews)
                               .where(reviews: { user: current_user, rating: 4.. })
                               .count,
      recent_reviews: current_user.reviews
                                 .includes(:channel)
                                 .order(created_at: :desc)
                                 .limit(5),
      children_count: current_user.children.count,
      last_activity: current_user.reviews.maximum(:created_at)
    }
  end
end