class CategoriesController < ApplicationController
  before_action :set_category, only: [:show]

  def index
    @categories = Category.includes(:channels).order(:name)
    @featured_categories = @categories.limit(8)
  end

  def show
    @channels = @category.channels.approved
                        .includes(:categories, :channel_analysis)
    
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
    
    # 추가 필터링
    if params[:age_group].present?
      @channels = @channels.where("target_age_min <= ? AND target_age_max >= ?", 
                                 params[:age_group], params[:age_group])
    end
    
    if params[:language].present?
      @channels = @channels.where(language: params[:language])
    end
    
    @channels = @channels.page(params[:page])
    @channel_count = @category.channels.approved.count
  end

  private

  def set_category
    @category = Category.find(params[:id])
  end
end