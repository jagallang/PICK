class CommentsController < ApplicationController
  # before_action :authenticate_user! # 나중에 활성화
  before_action :set_community_post
  before_action :set_comment, only: [:show, :edit, :update, :destroy]

  def create
    @comment = @community_post.comments.build(comment_params)
    @comment.user = current_user if current_user
    
    if @comment.save
      redirect_to @community_post, notice: '댓글이 작성되었습니다.'
    else
      redirect_to @community_post, alert: '댓글 작성에 실패했습니다.'
    end
  end

  def edit
    redirect_to @community_post, alert: '권한이 없습니다.' unless can_edit?
  end

  def update
    redirect_to @community_post, alert: '권한이 없습니다.' and return unless can_edit?
    
    if @comment.update(comment_params)
      redirect_to @community_post, notice: '댓글이 수정되었습니다.'
    else
      redirect_to @community_post, alert: '댓글 수정에 실패했습니다.'
    end
  end

  def destroy
    redirect_to @community_post, alert: '권한이 없습니다.' and return unless can_edit?
    
    @comment.destroy
    redirect_to @community_post, notice: '댓글이 삭제되었습니다.'
  end

  private

  def set_community_post
    @community_post = CommunityPost.find(params[:community_post_id])
  end

  def set_comment
    @comment = @community_post.comments.find(params[:id])
  end

  def comment_params
    params.require(:comment).permit(:content)
  end

  def can_edit?
    current_user && (current_user == @comment.user || current_user.admin?)
  end
end