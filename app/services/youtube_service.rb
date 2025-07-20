require 'google/apis/youtube_v3'

class YoutubeService
  include Google::Apis::YoutubeV3

  def initialize
    @service = YouTubeService.new
    @service.key = Rails.application.config.youtube_api_key
  end

  # 채널 정보를 가져오는 메서드
  def fetch_channel_info(channel_id)
    begin
      response = @service.list_channels(
        'snippet,statistics,brandingSettings',
        id: channel_id
      )
      
      return nil if response.items.empty?
      
      channel = response.items.first
      {
        title: channel.snippet.title,
        description: channel.snippet.description,
        thumbnail_url: channel.snippet.thumbnails.high&.url,
        subscriber_count: channel.statistics.subscriber_count.to_i,
        video_count: channel.statistics.video_count.to_i,
        view_count: channel.statistics.view_count.to_i,
        published_at: channel.snippet.published_at,
        default_language: channel.snippet.default_language,
        country: channel.snippet.country,
        keywords: channel.branding_settings&.channel&.keywords
      }
    rescue Google::Apis::Error => e
      Rails.logger.error "YouTube API Error: #{e.message}"
      nil
    end
  end

  # 채널의 최신 동영상을 가져오는 메서드
  def fetch_channel_videos(channel_id, max_results = 10)
    begin
      # 1. 채널의 업로드 플레이리스트 ID 가져오기
      channel_response = @service.list_channels(
        'contentDetails',
        id: channel_id
      )
      
      return [] if channel_response.items.empty?
      
      uploads_playlist_id = channel_response.items.first.content_details.related_playlists.uploads
      
      # 2. 업로드 플레이리스트의 동영상 목록 가져오기
      playlist_response = @service.list_playlist_items(
        'snippet',
        playlist_id: uploads_playlist_id,
        max_results: max_results
      )
      
      video_ids = playlist_response.items.map { |item| item.snippet.resource_id.video_id }
      
      # 3. 동영상 상세 정보 가져오기
      videos_response = @service.list_videos(
        'snippet,statistics,contentDetails',
        id: video_ids.join(',')
      )
      
      videos_response.items.map do |video|
        {
          video_id: video.id,
          title: video.snippet.title,
          description: video.snippet.description,
          thumbnail_url: video.snippet.thumbnails.high&.url,
          published_at: video.snippet.published_at,
          duration: video.content_details.duration,
          view_count: video.statistics.view_count.to_i,
          like_count: video.statistics.like_count.to_i,
          comment_count: video.statistics.comment_count.to_i,
          tags: video.snippet.tags
        }
      end
    rescue Google::Apis::Error => e
      Rails.logger.error "YouTube API Error: #{e.message}"
      []
    end
  end

  # 채널 검색 메서드
  def search_channels(query, max_results = 10)
    begin
      response = @service.list_searches(
        'snippet',
        q: query,
        type: 'channel',
        max_results: max_results,
        order: 'relevance'
      )
      
      response.items.map do |item|
        {
          channel_id: item.snippet.channel_id,
          title: item.snippet.title,
          description: item.snippet.description,
          thumbnail_url: item.snippet.thumbnails.high&.url,
          published_at: item.snippet.published_at
        }
      end
    rescue Google::Apis::Error => e
      Rails.logger.error "YouTube API Error: #{e.message}"
      []
    end
  end

  # 교육적 콘텐츠 키워드로 채널 검색
  def search_educational_channels(age_group = 'all', language = 'ko')
    educational_keywords = {
      'all' => ['교육', '학습', '공부', '배움', '어린이', '키즈'],
      'preschool' => ['유아', '어린이', '놀이', '동요', '숫자', '한글'],
      'elementary' => ['초등', '과학', '수학', '영어', '역사', '실험'],
      'middle' => ['중등', '중학교', '학습', '시험', '입시']
    }
    
    keywords = educational_keywords[age_group] || educational_keywords['all']
    
    all_channels = []
    keywords.each do |keyword|
      channels = search_channels("#{keyword} #{language == 'ko' ? '한국어' : 'english'}", 5)
      all_channels.concat(channels)
    end
    
    # 중복 제거
    all_channels.uniq { |channel| channel[:channel_id] }
  end

  # YouTube URL에서 채널 ID 추출
  def extract_channel_id(url)
    # YouTube 채널 URL에서 채널 ID 추출
    patterns = [
      /youtube\.com\/channel\/([a-zA-Z0-9_-]+)/,
      /youtube\.com\/c\/([a-zA-Z0-9_-]+)/,
      /youtube\.com\/user\/([a-zA-Z0-9_-]+)/,
      /youtube\.com\/@([a-zA-Z0-9_-]+)/
    ]
    
    patterns.each do |pattern|
      match = url.match(pattern)
      return match[1] if match
    end
    
    # 직접 채널 ID인 경우
    return url if url.match?(/^[a-zA-Z0-9_-]{24}$/)
    
    nil
  end

  # 채널의 교육적 적합성 분석
  def analyze_channel_educational_content(channel_id)
    videos = fetch_channel_videos(channel_id, 20)
    return { score: 0, reasons: [] } if videos.empty?
    
    educational_keywords = [
      '교육', '학습', '공부', '배움', '가르치', '설명', '해설',
      '수학', '과학', '영어', '한글', '역사', '지리', '예술',
      '실험', '탐구', '발견', '창의', '상상', '놀이'
    ]
    
    inappropriate_keywords = [
      '폭력', '무서운', '겁나는', '화나는', '싸움', '욕설'
    ]
    
    educational_score = 0
    total_videos = videos.length
    reasons = []
    
    videos.each do |video|
      title_description = "#{video[:title]} #{video[:description]}".downcase
      
      # 교육적 키워드 점수
      educational_keywords.each do |keyword|
        if title_description.include?(keyword)
          educational_score += 1
          break
        end
      end
      
      # 부적절한 키워드 감점
      inappropriate_keywords.each do |keyword|
        if title_description.include?(keyword)
          educational_score -= 2
          reasons << "부적절한 키워드 발견: #{keyword}"
          break
        end
      end
    end
    
    # 0-100 점수로 변환
    final_score = [(educational_score.to_f / total_videos * 100).round, 100].min
    final_score = [final_score, 0].max
    
    if final_score >= 70
      reasons << "높은 교육적 가치"
    elsif final_score >= 50
      reasons << "적절한 교육적 콘텐츠"
    else
      reasons << "교육적 콘텐츠 부족"
    end
    
    {
      score: final_score,
      total_videos_analyzed: total_videos,
      educational_content_ratio: educational_score.to_f / total_videos,
      reasons: reasons
    }
  end
end