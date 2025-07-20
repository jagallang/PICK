class ChannelAnalysisJob < ApplicationJob
  queue_as :default

  def perform(channel_id)
    channel = Channel.find(channel_id)
    youtube_service = YoutubeService.new
    
    # YouTube API에서 채널 정보 가져오기
    youtube_data = youtube_service.fetch_channel_info(channel.youtube_channel_id)
    
    if youtube_data
      # 채널 정보 업데이트
      channel.update!(
        subscriber_count: youtube_data[:subscriber_count],
        video_count: youtube_data[:video_count],
        view_count: youtube_data[:view_count],
        last_analyzed_at: Time.current
      )
      
      # 교육적 콘텐츠 분석
      analysis_result = youtube_service.analyze_channel_educational_content(channel.youtube_channel_id)
      
      # 분석 결과 저장 또는 업데이트
      channel_analysis = channel.channel_analysis || channel.build_channel_analysis
      channel_analysis.update!(
        educational_score: analysis_result[:score],
        content_appropriateness: analysis_result[:score] >= 70 ? 'excellent' : 
                                analysis_result[:score] >= 50 ? 'good' : 'needs_review',
        analysis_notes: analysis_result[:reasons].join(', '),
        last_updated: Time.current
      )
      
      # 최신 동영상 정보 가져오기 및 저장
      videos = youtube_service.fetch_channel_videos(channel.youtube_channel_id, 10)
      videos.each do |video_data|
        video = channel.videos.find_or_initialize_by(youtube_video_id: video_data[:video_id])
        video.update!(
          title: video_data[:title],
          description: video_data[:description],
          thumbnail_url: video_data[:thumbnail_url],
          published_at: video_data[:published_at],
          duration: video_data[:duration],
          view_count: video_data[:view_count],
          like_count: video_data[:like_count]
        )
      end
      
      Rails.logger.info "Channel analysis completed for #{channel.name}"
    else
      Rails.logger.error "Failed to fetch YouTube data for channel #{channel.name}"
    end
  rescue StandardError => e
    Rails.logger.error "Channel analysis failed for #{channel.name}: #{e.message}"
    raise e
  end
end