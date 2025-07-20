require 'net/http'
require 'json'

class YoutubeApiService
  BASE_URL = 'https://www.googleapis.com/youtube/v3'
  
  def initialize
    @api_key = ENV['YOUTUBE_API_KEY'] || Rails.application.credentials.youtube_api_key
    raise 'YouTube API key is not configured' if @api_key.blank?
  end
  
  # 채널 정보 조회
  def get_channel_info(channel_id)
    url = "#{BASE_URL}/channels"
    params = {
      part: 'snippet,statistics,brandingSettings',
      id: channel_id,
      key: @api_key
    }
    
    response = make_request(url, params)
    return nil unless response['items']&.any?
    
    channel_data = response['items'].first
    {
      channel_id: channel_data['id'],
      title: channel_data['snippet']['title'],
      description: channel_data['snippet']['description'],
      thumbnail_url: channel_data['snippet']['thumbnails']['high']['url'],
      subscriber_count: channel_data['statistics']['subscriberCount']&.to_i,
      video_count: channel_data['statistics']['videoCount']&.to_i,
      view_count: channel_data['statistics']['viewCount']&.to_i,
      published_at: channel_data['snippet']['publishedAt'],
      country: channel_data['snippet']['country'] || 'KR',
      language: detect_language(channel_data['snippet']['title'], channel_data['snippet']['description'])
    }
  rescue => e
    Rails.logger.error "YouTube API Error: #{e.message}"
    nil
  end
  
  # 채널의 최신 비디오 조회
  def get_channel_videos(channel_id, max_results = 10)
    url = "#{BASE_URL}/search"
    params = {
      part: 'snippet',
      channelId: channel_id,
      type: 'video',
      order: 'date',
      maxResults: max_results,
      key: @api_key
    }
    
    response = make_request(url, params)
    return [] unless response['items']&.any?
    
    response['items'].map do |video|
      {
        video_id: video['id']['videoId'],
        title: video['snippet']['title'],
        description: video['snippet']['description'],
        thumbnail_url: video['snippet']['thumbnails']['high']['url'],
        published_at: video['snippet']['publishedAt'],
        channel_id: video['snippet']['channelId'],
        channel_title: video['snippet']['channelTitle']
      }
    end
  rescue => e
    Rails.logger.error "YouTube API Error: #{e.message}"
    []
  end
  
  # 비디오 상세 정보 조회
  def get_video_info(video_id)
    url = "#{BASE_URL}/videos"
    params = {
      part: 'snippet,statistics,contentDetails',
      id: video_id,
      key: @api_key
    }
    
    response = make_request(url, params)
    return nil unless response['items']&.any?
    
    video_data = response['items'].first
    {
      video_id: video_data['id'],
      title: video_data['snippet']['title'],
      description: video_data['snippet']['description'],
      thumbnail_url: video_data['snippet']['thumbnails']['high']['url'],
      channel_id: video_data['snippet']['channelId'],
      channel_title: video_data['snippet']['channelTitle'],
      duration: parse_duration(video_data['contentDetails']['duration']),
      view_count: video_data['statistics']['viewCount']&.to_i,
      like_count: video_data['statistics']['likeCount']&.to_i,
      published_at: video_data['snippet']['publishedAt'],
      category_id: video_data['snippet']['categoryId']
    }
  rescue => e
    Rails.logger.error "YouTube API Error: #{e.message}"
    nil
  end
  
  # 채널 검색 (어린이 적합성 필터링 포함)
  def search_channels(query, max_results = 10)
    url = "#{BASE_URL}/search"
    params = {
      part: 'snippet',
      type: 'channel',
      q: query,
      maxResults: 50, # 더 많은 결과를 가져와서 필터링 적용
      key: @api_key,
      regionCode: 'KR',
      relevanceLanguage: 'ko',
      safeSearch: 'strict'  # 안전 검색 활성화
    }
    
    response = make_request(url, params)
    return [] unless response['items']&.any?
    
    channels = response['items'].map do |channel|
      channel_id = channel['id']['channelId']
      
      # 각 채널의 상세 정보를 가져와서 필터링에 사용
      detailed_info = get_channel_info(channel_id)
      next nil unless detailed_info
      
      base_info = {
        channel_id: channel_id,
        title: channel['snippet']['title'],
        description: channel['snippet']['description'],
        thumbnail_url: channel['snippet']['thumbnails']['high']['url'],
        published_at: channel['snippet']['publishedAt']
      }
      
      # 어린이 적합성 검사 (채널 정보 + 최신 비디오 분석)
      if kid_friendly_channel?(base_info.merge(detailed_info)) && 
         kid_friendly_recent_videos?(channel_id)
        base_info.merge(
          subscriber_count: detailed_info[:subscriber_count],
          video_count: detailed_info[:video_count],
          language: detailed_info[:language]
        )
      else
        Rails.logger.info "Filtered out channel: #{base_info[:title]} (ID: #{channel_id})"
        nil
      end
    end.compact
    
    # 요청된 개수만큼 반환
    channels.first(max_results)
  rescue => e
    Rails.logger.error "YouTube API Error: #{e.message}"
    []
  end
  
  # URL에서 채널 ID 추출
  def extract_channel_id_from_url(url)
    return url unless url.include?('youtube.com')
    
    # 다양한 YouTube URL 형식 지원
    patterns = [
      %r{youtube\.com/channel/([a-zA-Z0-9_-]+)},
      %r{youtube\.com/c/([a-zA-Z0-9_-]+)},
      %r{youtube\.com/user/([a-zA-Z0-9_-]+)},
      %r{youtube\.com/@([a-zA-Z0-9_-]+)}
    ]
    
    patterns.each do |pattern|
      match = url.match(pattern)
      return match[1] if match
    end
    
    # Custom URL인 경우 채널명으로 검색
    if url.match(%r{youtube\.com/c/([^/?]+)})
      channel_name = $1
      search_results = search_channels(channel_name, 1)
      return search_results.first&.dig(:channel_id) if search_results.any?
    end
    
    url
  end
  
  private
  
  def make_request(url, params)
    uri = URI(url)
    uri.query = URI.encode_www_form(params)
    
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    
    request = Net::HTTP::Get.new(uri)
    response = http.request(request)
    
    if response.code.to_i == 200
      JSON.parse(response.body)
    else
      Rails.logger.error "YouTube API Request Failed: #{response.code} - #{response.body}"
      {}
    end
  end
  
  def parse_duration(duration)
    # ISO 8601 형식 파싱 (PT15M33S -> 933초)
    match = duration.match(/PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?/)
    return 0 unless match
    
    hours = match[1].to_i
    minutes = match[2].to_i  
    seconds = match[3].to_i
    
    hours * 3600 + minutes * 60 + seconds
  end
  
  def detect_language(title, description)
    korean_chars = title.to_s + description.to_s
    korean_ratio = korean_chars.scan(/[가-힣]/).length.to_f / korean_chars.length
    
    korean_ratio > 0.1 ? 'ko' : 'en'
  end
  
  # 최신 비디오가 어린이에게 적합한지 확인
  def kid_friendly_recent_videos?(channel_id, check_count = 3)
    begin
      recent_videos = get_channel_videos(channel_id, check_count)
      return true if recent_videos.empty? # 비디오가 없으면 일단 통과
      
      # 최신 비디오들의 제목과 설명 분석
      inappropriate_count = 0
      
      recent_videos.each do |video|
        video_text = "#{video[:title]} #{video[:description]}".downcase
        
        # 부적절한 키워드 체크
        adult_keywords = [
          '성인', '19금', '술', '담배', '폭력', '피', '죽음',
          'adult', 'mature', 'violence', 'blood', 'sex', 'nude'
        ]
        
        if adult_keywords.any? { |keyword| video_text.include?(keyword) }
          inappropriate_count += 1
        end
        
        # 의심스러운 패턴 체크
        suspicious_patterns = [
          /\d{2,4}년생/,
          /성인.*전용/,
          /19.*금/,
          /adult.*only/i,
          /\+18/
        ]
        
        if suspicious_patterns.any? { |pattern| video_text.match?(pattern) }
          inappropriate_count += 1
        end
      end
      
      # 부적절한 비디오가 50% 이상이면 필터링
      inappropriate_ratio = inappropriate_count.to_f / recent_videos.length
      inappropriate_ratio < 0.5
      
    rescue => e
      Rails.logger.error "Recent videos check error: #{e.message}"
      true # 에러 시 통과 (너무 엄격하지 않게)
    end
  end

  # 어린이에게 적합한 채널인지 판단 (매우 관대한 기준)
  def kid_friendly_channel?(channel_info)
    title = channel_info[:title].to_s.downcase
    description = channel_info[:description].to_s.downcase
    
    # 매우 위험한 성인 콘텐츠만 차단
    dangerous_keywords = [
      '성인', '19금', '성관계', '섹스', '야동', '포르노',
      '도박', '카지노', '베팅', '폭력', '살인', '피',
      '자살', '테러', '전쟁', '욕설', '혐오',
      'adult', 'porn', 'nude', 'naked', 'sex', 'sexual',
      'gambling', 'casino', 'violence', 'blood', 'death'
    ]
    
    # 명백히 위험한 패턴만 체크
    dangerous_patterns = [
      /성인.*전용/, # 성인 전용
      /19.*금/, # 19금
      /adult.*only/i,
      /\+18/,
      /nsfw/i
    ]
    
    content_text = "#{title} #{description}"
    
    # 명백히 위험한 패턴만 차단
    return false if dangerous_patterns.any? { |pattern| content_text.match?(pattern) }
    
    # 매우 위험한 키워드만 체크 (관대한 기준)
    dangerous_score = dangerous_keywords.count { |keyword| content_text.include?(keyword) }
    return false if dangerous_score >= 2 # 2개 이상의 위험 키워드가 있으면 필터링
    
    # 나머지는 모두 통과
    true
  rescue => e
    Rails.logger.error "Kid-friendly check error: #{e.message}"
    true # 에러 시 통과 (관대한 접근)
  end
end