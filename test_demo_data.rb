# 테스트용 데모 데이터 생성 스크립트

puts "🎯 NewTube Kids 테스트 데이터 생성 중..."

# 테스트용 사용자 생성
user = User.find_by(email: 'parent@test.com')
if user.nil?
  user = User.create!(
    name: '김부모',
    email: 'parent@test.com',
    password: 'password123',
    password_confirmation: 'password123',
    role: 'parent'
  )
end

puts "👤 테스트 부모 계정: #{user.email}"

# 테스트용 자녀 생성
child = user.children.find_by(name: '지민이')
if child.nil?
  child = user.children.create!(
    name: '지민이',
    birth_date: 8.years.ago.to_date,
    gender: 'male'
  )
end

puts "👶 테스트 자녀: #{child.name} (#{child.age}세)"

# 시청 규칙 생성
viewing_rule = child.viewing_rules.find_or_create_by(id: 1) do |vr|
  vr.daily_limit = 60  # 1시간
  vr.notifications_enabled = true
  vr.strict_mode = false
  vr.allowed_time_start = Time.parse('16:00')  # 오후 4시
  vr.allowed_time_end = Time.parse('20:00')    # 오후 8시
end

puts "⏰ 시청 규칙: 일일 #{viewing_rule.daily_limit}분 제한"

# 허용된 채널 (안전한 키즈 채널들)
safe_channels_data = [
  { youtube_id: 'UCdYAhBXW05rFdBzV7qPPcmw', name: '뽀로로' },
  { youtube_id: 'UCYzlKUCmhJKb9U1IBzAoP3Q', name: '핑크퐁' },
  { youtube_id: 'UCfv_9Y1oQxf3Lh0WNNOJyHg', name: '놓지마 매일 밥상' },
  { youtube_id: 'UCuCqEjqWSNaSDwBVj-VtJ_w', name: '라바 LARVA' }
]

safe_channels_data.each do |channel_data|
  # 채널 레코드 생성
  channel = Channel.find_or_create_by(youtube_channel_id: channel_data[:youtube_id]) do |c|
    c.name = channel_data[:name]
    c.description = "#{channel_data[:name]} 공식 채널"
    c.status = 'approved'
    c.target_age_min = 3
    c.target_age_max = 12
    c.language = 'ko'
  end
  
  # 허용 채널 레코드 생성
  allowed = child.allowed_channels.find_or_create_by(channel_youtube_id: channel_data[:youtube_id]) do |ac|
    ac.channel = channel
    ac.added_by = user
    ac.reason = '부모 승인'
  end
  
  puts "✅ 허용 채널: #{channel_data[:name]} (#{channel_data[:youtube_id]})"
end

# 차단된 채널 (부적절한 콘텐츠)
blocked_channels_data = [
  { youtube_id: 'UC29ju8bIPH5as8OGnQzwJyA', name: '차단채널1' },
  { youtube_id: 'UCX6OQ3DkcsbYNE6H8uQQuVA', name: '차단채널2' }
]

blocked_channels_data.each do |channel_data|
  # 채널 레코드 생성
  channel = Channel.find_or_create_by(youtube_channel_id: channel_data[:youtube_id]) do |c|
    c.name = channel_data[:name]
    c.description = "차단된 채널"
    c.status = 'rejected'
    c.target_age_min = 18
    c.target_age_max = 99
    c.language = 'ko'
  end
  
  # 차단 채널 레코드 생성
  blocked = child.blocked_channels.find_or_create_by(channel_youtube_id: channel_data[:youtube_id]) do |bc|
    bc.channel = channel
    bc.reason = '부적절한 콘텐츠'
    bc.blocked_by = user
  end
  
  puts "🚫 차단 채널: #{channel_data[:name]} (#{channel_data[:youtube_id]})"
end

# 테스트용 시청 기록 생성 (오늘)
test_videos = [
  {
    youtube_video_id: 'dQw4w9WgXcQ',
    video_title: '뽀로로와 친구들 - 겨울이야기',
    channel_id: 'UCdYAhBXW05rFdBzV7qPPcmw',
    channel_name: '뽀로로',
    duration: 300,  # 5분
    category: '교육',
    watched_at: 2.hours.ago
  },
  {
    youtube_video_id: 'abc123xyz',
    video_title: '핑크퐁 상어가족 율동',
    channel_id: 'UCYzlKUCmhJKb9U1IBzAoP3Q',
    channel_name: '핑크퐁',
    duration: 180,  # 3분
    category: '음악',
    watched_at: 1.hour.ago
  },
  {
    youtube_video_id: 'def456uvw',
    video_title: '라바 시즌2 에피소드1',
    channel_id: 'UCuCqEjqWSNaSDwBVj-VtJ_w',
    channel_name: '라바 LARVA',
    duration: 420,  # 7분
    category: '오락',
    watched_at: 30.minutes.ago
  }
]

test_videos.each do |video_data|
  watch = child.watch_histories.find_or_create_by(youtube_video_id: video_data[:youtube_video_id]) do |wh|
    wh.video_title = video_data[:video_title]
    wh.channel_id = video_data[:channel_id]
    wh.channel_name = video_data[:channel_name]
    wh.duration = video_data[:duration]
    wh.category = video_data[:category]
    wh.watched_at = video_data[:watched_at]
  end
  
  puts "📺 시청 기록: #{video_data[:video_title]} (#{video_data[:duration]/60}분)"
end

puts ""
puts "🎉 테스트 데이터 생성 완료!"
puts ""
puts "📊 요약:"
puts "- 부모: #{user.email}"
puts "- 자녀: #{child.name} (#{child.age}세)"
puts "- 일일 제한: #{viewing_rule.daily_limit}분"
puts "- 허용 채널: #{child.allowed_channels.count}개"
puts "- 차단 채널: #{child.blocked_channels.count}개"
puts "- 오늘 시청: #{child.watch_histories.today.sum(:duration)/60}분"
puts ""
puts "🧪 테스트 방법:"
puts "1. Chrome Extension 설치 및 활성화"
puts "2. YouTube에서 허용된 채널 영상 시청 (정상 재생)"
puts "3. YouTube에서 차단된 채널 영상 시청 (차단 메시지)"
puts "4. Rails 웹앱에서 실시간 모니터링 확인"
puts "5. 시청 시간 제한 도달 테스트"