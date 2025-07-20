class SearchController < ApplicationController
  def index
    @query = params[:q]
    @search_type = params[:search_type] || 'all'
    @results = {}

    if @query.present?
      Rails.logger.info "검색 시작: 검색어='#{@query}', 타입='#{@search_type}'"
      
      case @search_type
      when 'channels'
        @results[:channels] = search_channels
        @results[:youtube_channels] = []
        @results[:community_posts] = []
      when 'youtube'
        @results[:channels] = []
        @results[:community_posts] = []
        begin
          Rails.logger.info "YouTube 전용 검색 실행"
          @results[:youtube_channels] = search_youtube_channels
          Rails.logger.info "YouTube 전용 검색 완료: #{@results[:youtube_channels].length}개"
        rescue => e
          Rails.logger.error "YouTube 검색 실패: #{e.message}"
          Rails.logger.error e.backtrace.first(5)
          @results[:youtube_channels] = []
        end
      when 'community'
        @results[:channels] = []
        @results[:youtube_channels] = []
        @results[:community_posts] = search_community_posts
      else
        # 전체 검색
        @results[:channels] = search_channels
        @results[:community_posts] = search_community_posts
        begin
          Rails.logger.info "전체 검색에서 YouTube 검색 실행"
          @results[:youtube_channels] = search_youtube_channels
          Rails.logger.info "전체 검색에서 YouTube 검색 완료: #{@results[:youtube_channels].length}개"
        rescue => e
          Rails.logger.error "YouTube 검색 실패: #{e.message}"
          Rails.logger.error e.backtrace.first(5)
          @results[:youtube_channels] = []
        end
      end
      
      # 디버깅용 로그
      Rails.logger.info "최종 검색 결과: 채널 #{@results[:channels]&.length || 0}개, YouTube #{@results[:youtube_channels]&.length || 0}개, 커뮤니티 #{@results[:community_posts]&.length || 0}개"
    else
      # 검색어가 없을 때 초기화
      @results[:channels] = []
      @results[:youtube_channels] = []
      @results[:community_posts] = []
    end
  end

  def analyze_youtube_channel
    @channel_url = params[:channel_url]
    @analysis_result = nil
    @error = nil

    if @channel_url.present?
      begin
        youtube_service = YoutubeApiService.new
        channel_id = extract_channel_id(@channel_url)
        
        # 만약 채널 ID가 없으면 검색으로 찾아보기
        unless channel_id
          # URL에서 채널명 추출하여 검색
          channel_name = extract_channel_name(@channel_url)
          if channel_name
            search_results = youtube_service.search_channels(channel_name, 1)
            channel_id = search_results.first[:channel_id] if search_results.any?
          end
        end
        
        if channel_id
          @analysis_result = youtube_service.get_channel_info(channel_id)
          
          if @analysis_result
            # 채널 비디오 분석
            videos = youtube_service.get_channel_videos(channel_id, 10)
            @analysis_result[:recent_videos] = videos
            @analysis_result[:video_count_analysis] = videos.length
            
            # 교육적 콘텐츠 분석 (키워드 기반)
            educational_score = analyze_educational_content(@analysis_result, videos)
            @analysis_result[:educational_analysis] = {
              score: educational_score,
              level: educational_score >= 70 ? 'high' : educational_score >= 50 ? 'medium' : 'low'
            }
            
            # 기존 채널인지 확인
            @existing_channel = Channel.find_by(youtube_channel_id: channel_id)
          else
            @error = "채널 정보를 가져올 수 없습니다. URL을 확인해주세요."
          end
        else
          @error = "올바른 YouTube 채널 URL을 입력해주세요."
        end
      rescue => e
        Rails.logger.error "YouTube 채널 분석 오류: #{e.message}"
        @error = "채널 분석 중 오류가 발생했습니다. 잠시 후 다시 시도해주세요."
      end
    end

    render :analyze
  end

  def quick_add_channel
    channel_id = params[:channel_id]
    
    if channel_id.present?
      begin
        youtube_service = YoutubeApiService.new
        channel_info = youtube_service.get_channel_info(channel_id)
        
        if channel_info
          # 새 채널 생성
          channel = Channel.new(
            name: channel_info[:title],
            description: channel_info[:description]&.truncate(500),
            youtube_channel_id: channel_id,
            youtube_url: "https://www.youtube.com/channel/#{channel_id}",
            thumbnail_url: channel_info[:thumbnail_url],
            subscriber_count: channel_info[:subscriber_count],
            video_count: channel_info[:video_count],
            view_count: channel_info[:view_count],
            language: channel_info[:language] || 'ko',
            status: 'pending', # 관리자 승인 대기
            target_age_min: 2,
            target_age_max: 12
          )
          
          if channel.save
            # 간단한 교육 분석 생성
            videos = youtube_service.get_channel_videos(channel_id, 5)
            educational_score = analyze_educational_content(channel_info, videos)
            
            ChannelAnalysis.create!(
              channel: channel,
              educational_score: educational_score,
              content_quality_score: [educational_score + rand(-10..10), 100].min.clamp(0, 100),
              age_appropriateness_score: [educational_score + rand(-5..5), 100].min.clamp(0, 100),
              analyzed_at: Time.current
            )
            
            redirect_to search_path(q: params[:original_query]), 
                        notice: '채널이 추가되었습니다. 관리자 승인 후 서비스에 반영됩니다.'
          else
            redirect_to search_path(q: params[:original_query]), 
                        alert: '채널 추가에 실패했습니다.'
          end
        else
          redirect_to search_path(q: params[:original_query]), 
                      alert: '채널 정보를 가져올 수 없습니다.'
        end
      rescue => e
        Rails.logger.error "채널 추가 오류: #{e.message}"
        redirect_to search_path(q: params[:original_query]), 
                    alert: '채널 추가 중 오류가 발생했습니다.'
      end
    else
      redirect_to search_path, alert: '잘못된 요청입니다.'
    end
  end

  private

  def search_channels
    Channel.approved
           .includes(:categories, :channel_analysis)
           .where("name ILIKE ? OR description ILIKE ?", "%#{@query}%", "%#{@query}%")
           .limit(10)
  end

  def search_youtube_channels
    return [] unless @query.present?
    
    begin
      Rails.logger.info "YouTube 검색 시작 (어린이 필터링 포함): #{@query}"
      youtube_service = YoutubeApiService.new
      
      # YouTube API 서비스에서 이미 어린이 적합성 필터링된 결과를 받음
      results = youtube_service.search_channels(@query, 8)
      Rails.logger.info "필터링된 YouTube API 검색 결과: #{results.length}개"
      
      # 이미 등록된 채널 제외
      existing_channel_ids = Channel.pluck(:youtube_channel_id)
      filtered_results = results.reject { |result| existing_channel_ids.include?(result[:channel_id]) }
      Rails.logger.info "등록된 채널 제외 후 결과: #{filtered_results.length}개"
      
      # 결과가 이미 YouTube API 서비스에서 보강되어 있음
      filtered_results
    rescue => e
      Rails.logger.error "YouTube 검색 오류: #{e.message}"
      []
    end
  end

  def search_community_posts
    CommunityPost.published
                 .includes(:user, :channel)
                 .where("title ILIKE ? OR content ILIKE ?", "%#{@query}%", "%#{@query}%")
                 .order(created_at: :desc)
                 .limit(10)
  end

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
    
    # 직접 채널 ID인 경우 (UC로 시작하는 24자리)
    return url if url.match?(/^UC[a-zA-Z0-9_-]{22}$/)
    
    nil
  end
  
  def extract_channel_name(url)
    # URL에서 채널명 추출
    patterns = [
      /youtube\.com\/c\/([a-zA-Z0-9_-]+)/,
      /youtube\.com\/user\/([a-zA-Z0-9_-]+)/,
      /youtube\.com\/@([a-zA-Z0-9_-]+)/
    ]
    
    patterns.each do |pattern|
      match = url.match(pattern)
      return match[1] if match
    end
    
    nil
  end
  
  def analyze_educational_content(channel_info, videos)
    # 교육적 콘텐츠 분석 (키워드 기반)
    educational_keywords = [
      '교육', '학습', '배우기', '공부', '수학', '영어', '과학', '읽기', '쓰기',
      '아이', '어린이', '유아', '키즈', '어린이집', '유치원', '초등',
      '동요', '동화', '책읽기', '한글', '숫자', '색깔', '모양',
      'education', 'learning', 'kids', 'children', 'toddler', 'preschool'
    ]
    
    entertainment_keywords = [
      '게임', '놀이', '장난감', '만화', '애니메이션', '재미', '웃음',
      'game', 'play', 'toy', 'fun', 'cartoon', 'animation'
    ]
    
    # 채널명과 설명 분석
    title_text = channel_info[:title]&.downcase || ''
    description_text = channel_info[:description]&.downcase || ''
    
    # 비디오 제목들 분석
    video_texts = videos.map { |v| v[:title]&.downcase || '' }.join(' ')
    
    all_text = "#{title_text} #{description_text} #{video_texts}"
    
    # 교육적 키워드 점수
    educational_matches = educational_keywords.count { |keyword| all_text.include?(keyword) }
    entertainment_matches = entertainment_keywords.count { |keyword| all_text.include?(keyword) }
    
    # 기본 점수 계산
    base_score = 50
    educational_score = educational_matches * 8  # 교육 키워드당 8점
    entertainment_penalty = entertainment_matches * 3  # 오락 키워드당 -3점
    
    # 채널명에 교육 관련 키워드가 있으면 보너스
    title_bonus = educational_keywords.any? { |keyword| title_text.include?(keyword) } ? 15 : 0
    
    # 구독자 수에 따른 신뢰도 보정
    subscriber_bonus = case channel_info[:subscriber_count].to_i
    when 0..1000
      0
    when 1001..10000
      2
    when 10001..100000
      5
    when 100001..1000000
      8
    else
      10
    end
    
    final_score = base_score + educational_score - entertainment_penalty + title_bonus + subscriber_bonus
    [final_score, 100].min.clamp(0, 100)
  end
end