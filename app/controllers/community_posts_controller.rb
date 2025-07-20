class CommunityPostsController < ApplicationController
  # before_action :authenticate_user!, except: [:index, :show] # 나중에 활성화
  before_action :set_community_post, only: [:show, :edit, :update, :destroy, :increment_views]

  def index
    @community_posts = CommunityPost.includes(:user, :comments)
                                   .order(created_at: :desc)
    
    # 필터링
    if params[:category].present?
      @community_posts = @community_posts.where(category: params[:category])
    end
    
    if params[:search].present?
      @community_posts = @community_posts.where(
        "title ILIKE ? OR content ILIKE ?", 
        "%#{params[:search]}%", 
        "%#{params[:search]}%"
      )
    end
    
    @community_posts = @community_posts.page(params[:page])
    
    # 통계
    @stats = {
      total_posts: CommunityPost.count,
      total_comments: Comment.count,
      active_users: User.joins(:community_posts).distinct.count,
      popular_categories: CommunityPost.group(:category).count.sort_by { |k, v| -v }.first(5)
    }
  end

  def show
    increment_views
    @comment = Comment.new
    @comments = @community_post.comments.includes(:user).order(created_at: :asc)
    @related_posts = get_related_posts
  end

  def new
    @community_post = current_user&.community_posts&.build || CommunityPost.new
  end

  def create
    @community_post = current_user&.community_posts&.build(community_post_params) || CommunityPost.new(community_post_params)
    
    if @community_post.save
      redirect_to @community_post, notice: '게시글이 성공적으로 작성되었습니다.'
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    redirect_to community_posts_path, alert: '권한이 없습니다.' unless can_edit?
  end

  def update
    redirect_to community_posts_path, alert: '권한이 없습니다.' and return unless can_edit?
    
    if @community_post.update(community_post_params)
      redirect_to @community_post, notice: '게시글이 수정되었습니다.'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    redirect_to community_posts_path, alert: '권한이 없습니다.' and return unless can_edit?
    
    @community_post.destroy
    redirect_to community_posts_path, notice: '게시글이 삭제되었습니다.'
  end

  def increment_views
    @community_post.increment!(:views_count)
  end

  private

  def set_community_post
    @community_post = CommunityPost.find(params[:id])
  end

  def community_post_params
    params.require(:community_post).permit(:title, :content, :category, :channel_id)
  end

  def can_edit?
    current_user && (current_user == @community_post.user || current_user.admin?)
  end

  def get_related_posts
    related = CommunityPost.where.not(id: @community_post.id)
    
    if @community_post.category.present?
      related = related.where(category: @community_post.category)
    end
    
    if @community_post.channel.present?
      related = related.where(channel: @community_post.channel)
    end
    
    related.order(created_at: :desc).limit(5)
  end
end