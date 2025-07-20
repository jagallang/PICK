# PICK 서비스를 위한 기본 샘플 데이터 생성

puts "🌱 기본 데이터 생성을 시작합니다..."

# 카테고리 생성
puts "📚 카테고리 생성 중..."
categories_data = [
  { name: "동화책 읽기", slug: "dongwha", description: "아이들을 위한 동화책 읽어주기 콘텐츠" },
  { name: "한글 교육", slug: "hangeul", description: "한글 읽기와 쓰기를 배우는 교육 콘텐츠" },
  { name: "영어 교육", slug: "english", description: "유아 영어 학습을 위한 콘텐츠" },
  { name: "동요", slug: "songs", description: "아이들이 좋아하는 동요와 율동" },
  { name: "수학 놀이", slug: "math", description: "숫자와 수학을 재미있게 배우는 콘텐츠" }
]

categories = categories_data.map do |cat_data|
  Category.find_or_create_by!(name: cat_data[:name]) do |category|
    category.slug = cat_data[:slug]
    category.description = cat_data[:description]
  end
end

# 관리자 사용자 생성
puts "👤 관리자 사용자 생성 중..."
admin_user = User.find_or_create_by!(email: "admin@pick.com") do |user|
  user.name = "PICK 관리자"
  user.password = "password123"
  user.password_confirmation = "password123"
  user.role = "admin"
end

# 일반 사용자 생성
puts "👥 일반 사용자 생성 중..."
parent_user = User.find_or_create_by!(email: "parent@example.com") do |user|
  user.name = "테스트 부모"
  user.password = "password123"
  user.password_confirmation = "password123"
  user.role = "parent"
end

# 채널 생성
puts "📺 교육 채널 생성 중..."
channels_data = [
  {
    name: "핑크퐁 (Pinkfong)",
    description: "아이들이 사랑하는 핑크퐁의 교육 콘텐츠입니다. 동요, 동화, 율동 등 다양한 콘텐츠를 제공합니다.",
    youtube_channel_id: "UCcdwLMPsaU2ezNSJU1nFoBQ",
    subscriber_count: 5200000,
    language: "korean",
    target_age_min: 1,
    target_age_max: 6,
    status: "approved",
    category_names: ["동요", "한글 교육"]
  },
  {
    name: "뽀로로 (Pororo)",
    description: "꼬마 펭귄 뽀로로와 친구들의 재미있는 이야기와 교육 콘텐츠입니다.",
    youtube_channel_id: "UCZ53y1hn1hd5jbOElQN3FIw",
    subscriber_count: 3800000,
    language: "korean",
    target_age_min: 2,
    target_age_max: 7,
    status: "approved",
    category_names: ["동화책 읽기", "한글 교육"]
  },
  {
    name: "아기상어 채널",
    description: "세계적으로 인기있는 아기상어 동요와 교육 콘텐츠를 제공합니다.",
    youtube_channel_id: "UCGhDVa1fine6iWTsng96FVw",
    subscriber_count: 8900000,
    language: "korean",
    target_age_min: 1,
    target_age_max: 5,
    status: "approved",
    category_names: ["동요", "영어 교육"]
  }
]

channels = channels_data.map do |channel_data|
  channel = Channel.find_or_create_by!(name: channel_data[:name]) do |c|
    c.youtube_channel_id = channel_data[:youtube_channel_id]
    c.description = channel_data[:description]
    c.subscriber_count = channel_data[:subscriber_count]
    c.language = channel_data[:language]
    c.target_age_min = channel_data[:target_age_min]
    c.target_age_max = channel_data[:target_age_max]
    c.status = channel_data[:status]
    c.last_video_at = rand(30.days).seconds.ago
  end
  
  # 카테고리 연결
  channel_data[:category_names].each do |cat_name|
    category = categories.find { |c| c.name == cat_name }
    if category && !channel.categories.include?(category)
      channel.categories << category
    end
  end
  
  channel
end

# 채널 분석 데이터 생성
puts "📊 채널 분석 데이터 생성 중..."
channels.each do |channel|
  ChannelAnalysis.find_or_create_by!(channel: channel) do |analysis|
    analysis.educational_score = rand(3.5..5.0).round(1)
    analysis.safety_score = rand(4.0..5.0).round(1)
    analysis.engagement_score = rand(3.0..5.0).round(1)
    analysis.age_appropriateness = "#{channel.target_age_min}-#{channel.target_age_max}세"
    analysis.last_analyzed_at = rand(7.days).seconds.ago
    analysis.analysis_data = {
      summary: "전문가가 분석한 결과 아이들에게 안전하고 교육적인 콘텐츠로 평가됩니다.",
      strengths: ["교육적 가치", "연령 적합성", "안전한 내용"],
      recommendations: ["부모와 함께 시청 권장", "적절한 시청 시간 조절"]
    }
  end
end

# 샘플 비디오 생성
puts "🎥 샘플 비디오 생성 중..."
channels.each_with_index do |channel, channel_idx|
  3.times do |i|
    youtube_video_id = "sample_#{channel_idx}_#{i}"
    Video.find_or_create_by!(youtube_video_id: youtube_video_id) do |video|
      video.channel = channel
      video.title = "#{channel.name} - 교육 영상 #{i+1}"
      video.description = "#{channel.name}의 재미있고 교육적인 콘텐츠입니다."
      video.duration = rand(180..600)
      video.view_count = rand(10000..1000000)
      video.published_at = rand(30.days).seconds.ago
    end
  end
end

# 샘플 리뷰 생성
puts "💬 사용자 리뷰 생성 중..."
channels.each do |channel|
  Review.find_or_create_by!(user: parent_user, channel: channel) do |review|
    review.rating = rand(4..5)
    review.educational_score = rand(3..5)
    review.safety_score = rand(4..5)
    review.engagement_score = rand(3..5)
    review.content = "우리 아이가 정말 좋아해요! 교육적이면서도 재미있어서 자주 보여주고 있습니다."
    review.recommended = true
  end
end

# 자녀 정보 생성
puts "👶 자녀 정보 생성 중..."
Child.find_or_create_by!(user: parent_user, name: "민준이") do |child|
  child.birth_date = 4.years.ago.to_date
  child.gender = "male"
end

# Community Posts 생성
puts "💬 커뮤니티 게시글 생성 중..."

categories_for_posts = %w[question recommendation tip experience discussion]
sample_posts = [
  {
    title: "7세 아이에게 적합한 과학 실험 채널 추천해주세요",
    content: "안녕하세요. 7세 아들이 과학에 관심이 많아서 집에서 간단한 실험을 해볼 수 있는 유튜브 채널을 찾고 있습니다. 안전하면서도 교육적 가치가 높은 채널이 있을까요?",
    category: "question",
    post_type: "question"
  },
  {
    title: "호기심을 키우는 'Why?' 채널 강력 추천!",
    content: "우리 아이가 매일 보는 채널인데 정말 좋아요. 일상의 궁금증을 과학적으로 풀어주는 내용이 많고, 아이 수준에 맞게 설명해줍니다. 특히 '왜 하늘은 파란색일까?' 같은 영상이 인상깊었어요.",
    category: "recommendation",
    post_type: "recommendation"
  },
  {
    title: "유튜브 시청 시간 관리하는 우리 집만의 방법",
    content: "아이들이 유튜브를 너무 오래 보는 것 같아 걱정이었는데, 타이머 앱을 활용해서 시청 시간을 정해놓고 있어요. 30분 시청 후 10분 휴식하는 패턴으로 하니까 효과적이네요.",
    category: "tip",
    post_type: "discussion"
  },
  {
    title: "영어 동요로 시작한 우리 아이 영어 학습 경험담",
    content: "3세부터 영어 동요 채널을 꾸준히 보여줬는데, 이제 6세가 된 아이가 간단한 영어 단어들을 자연스럽게 말하네요. 무엇보다 영어에 대한 거부감이 없어진 게 가장 큰 성과 같아요.",
    category: "experience",
    post_type: "review"
  },
  {
    title: "아이들 콘텐츠 선별 기준에 대해 이야기해봐요",
    content: "요즘 너무 많은 키즈 콘텐츠가 있어서 어떤 걸 선택해야 할지 고민이 많아요. 여러분은 어떤 기준으로 콘텐츠를 선별하시나요? 교육적 가치, 재미, 안전성 등 어느 걸 가장 중요하게 생각하시는지 궁금해요.",
    category: "discussion",
    post_type: "discussion"
  }
]

sample_posts.each_with_index do |post_data, index|
  user = User.find_or_create_by!(email: "parent#{index + 1}@example.com") do |u|
    u.name = "부모#{index + 1}"
    u.password = "password123"
    u.password_confirmation = "password123"
    u.role = "parent"
  end

  # 일부 게시글에는 채널 연결
  channel = nil
  if post_data[:category] == "recommendation" && Channel.exists?
    channel = Channel.approved.sample
  end

  post = CommunityPost.find_or_create_by!(
    title: post_data[:title],
    user: user
  ) do |p|
    p.content = post_data[:content]
    p.category = post_data[:category]
    p.post_type = post_data[:post_type]
    p.channel = channel
    p.views_count = rand(10..100)
    p.status = 'published'
  end

  # 각 게시글에 1-3개의 댓글 추가
  rand(1..3).times do |comment_index|
    commenter = User.find_or_create_by!(email: "commenter#{index}#{comment_index}@example.com") do |u|
      u.name = "댓글러#{index}#{comment_index}"
      u.password = "password123"
      u.password_confirmation = "password123"
      u.role = "parent"
    end

    comment_contents = [
      "정말 도움이 되는 정보네요. 감사합니다!",
      "저희 집도 비슷한 경험이 있어요. 공감이 많이 됩니다.",
      "좋은 팁 공유해주셔서 고맙습니다. 한번 시도해볼게요!",
      "궁금했던 부분인데 속시원하게 해결됐어요.",
      "우리 아이도 이 방법으로 해봤는데 효과가 좋았어요."
    ]

    Comment.find_or_create_by!(
      community_post: post,
      user: commenter,
      content: comment_contents.sample
    )
  end
end

puts "✅ 기본 데이터 생성이 완료되었습니다!"
puts "📊 생성된 데이터:"
puts "  - 카테고리: #{Category.count}개"
puts "  - 사용자: #{User.count}명 (관리자 1명 포함)"
puts "  - 채널: #{Channel.count}개"
puts "  - 비디오: #{Video.count}개" 
puts "  - 리뷰: #{Review.count}개"
puts "  - 자녀: #{Child.count}명"
puts "  - 채널 분석: #{ChannelAnalysis.count}개"
puts "  - 커뮤니티 게시글: #{CommunityPost.count}개"
puts "  - 댓글: #{Comment.count}개"
puts ""
puts "🎯 테스트 계정:"
puts "  관리자: admin@pick.com / password123"
puts "  일반 사용자: parent@example.com / password123"