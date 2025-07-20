class Dashboard::ChildrenController < ApplicationController
  # before_action :authenticate_user! # 나중에 활성화
  before_action :set_child, only: [:show, :edit, :update, :destroy]

  def index
    @children = current_user&.children&.order(:name) || []
    @recommendations = get_recommendations_for_children
  end

  def show
    @age_appropriate_channels = get_age_appropriate_channels(@child)
    @recent_activities = get_recent_activities(@child)
  end

  def new
    @child = current_user&.children&.build || Child.new
  end

  def create
    @child = current_user&.children&.build(child_params) || Child.new(child_params)
    
    if @child.save
      redirect_to dashboard_child_path(@child), notice: '자녀 정보가 성공적으로 등록되었습니다.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @child.update(child_params)
      redirect_to dashboard_child_path(@child), notice: '자녀 정보가 업데이트되었습니다.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @child.destroy
    redirect_to dashboard_children_path, notice: '자녀 정보가 삭제되었습니다.'
  end

  private

  def set_child
    @child = current_user&.children&.find(params[:id]) || Child.find(params[:id])
  end

  def child_params
    params.require(:child).permit(:name, :birth_date, :gender, :interests, :learning_level, :special_needs)
  end

  def get_recommendations_for_children
    return {} unless current_user&.children&.any?
    
    recommendations = {}
    current_user.children.each do |child|
      recommendations[child.id] = get_age_appropriate_channels(child).limit(3)
    end
    recommendations
  end

  def get_age_appropriate_channels(child)
    return Channel.none unless child

    age = child.age
    age_group = case age
                when 0..6
                  'preschool'
                when 7..12
                  'elementary'
                when 13..15
                  'middle'
                else
                  'all'
                end
    
    channels = Channel.approved
                     .includes(:categories, :channel_analysis)
                     .where(age_group: [age_group, 'all'])
    
    # 관심사에 맞는 카테고리 우선
    if child.interests.present?
      interest_keywords = child.interests.split(',').map(&:strip)
      interest_categories = Category.where(
        'name ILIKE ANY (ARRAY[?])', 
        interest_keywords.map { |keyword| "%#{keyword}%" }
      )
      
      if interest_categories.any?
        channels = channels.joins(:categories)
                          .where(categories: { id: interest_categories.ids })
                          .distinct
      end
    end
    
    # 교육 점수 순으로 정렬
    channels.left_joins(:channel_analysis)
            .order('channel_analyses.educational_score DESC NULLS LAST')
  end

  def get_recent_activities(child)
    # 실제로는 자녀별 시청 기록이나 관심 표현을 추적할 수 있지만
    # 현재는 사용자의 최근 리뷰를 대신 사용
    current_user&.reviews&.includes(:channel)&.order(created_at: :desc)&.limit(5) || []
  end
end