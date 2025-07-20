# 테스트 데이터 생성 스크립트

puts "🎬 테스트 데이터 생성 시작..."

# 1. 테스트 사용자 생성
test_user = User.find_or_create_by(email: 'test_parent@example.com') do |u|
  u.name = '김부모'
  u.password = 'password123'
  u.password_confirmation = 'password123'
end

if test_user.persisted?
  puts "✅ 테스트 사용자 생성: #{test_user.email}"
else
  puts "❌ 사용자 생성 실패: #{test_user.errors.full_messages}"
  exit 1
end

# 2. 테스트 자녀 생성
test_child = test_user.children.find_or_create_by(name: '지훈이') do |c|
  c.birth_date = 5.years.ago.to_date
  c.gender = 'male'
end

if test_child.persisted?
  puts "✅ 테스트 자녀 생성: #{test_child.name} (#{Date.current.year - test_child.birth_date.year}세)"
else
  puts "❌ 자녀 생성 실패: #{test_child.errors.full_messages}"
  exit 1
end

# 3. 샘플 시청 기록 생성
watch_data = [
  { video_id: 'test_video_1', title: '뽀로로와 친구들 - 눈사람 만들기', duration: 420 },
  { video_id: 'test_video_2', title: '뽀로로 율동동요 - 곰 세 마리', duration: 180 },
  { video_id: 'test_video_3', title: '뽀로로 영어 배우기 - ABC송', duration: 360 },
  { video_id: 'test_video_4', title: '아기상어 동요 - 뚜루루뚜루', duration: 240 },
  { video_id: 'test_video_5', title: '핑크퐁 율동 - 상어 가족', duration: 300 }
]

watch_data.each_with_index do |data, i|
  WatchHistory.create!(
    child: test_child,
    youtube_video_id: data[:video_id],
    video_title: data[:title],
    channel_id: 'UCPUeGC_AL-OnDQORKhRm6iA',
    channel_name: '뽀로로(Pororo)',
    duration: data[:duration],
    category: '교육',
    watched_at: (i + 1).hours.ago
  )
end

puts "✅ #{WatchHistory.where(child: test_child).count}개 시청 기록 생성"

# 4. 안전 채널 추가
pororo_channel = Channel.find_by(youtube_channel_id: 'UCPUeGC_AL-OnDQORKhRm6iA')
if pororo_channel
  AllowedChannel.find_or_create_by(child: test_child, channel_youtube_id: pororo_channel.youtube_channel_id) do |ac|
    ac.channel = pororo_channel
    ac.reason = 'PICK 추천 채널'
  end
  puts "✅ 뽀로로 채널을 안전 목록에 추가"
end

# 5. 차단 채널 예시 (가상의 문제 채널)
BlockedChannel.find_or_create_by(child: test_child, channel_youtube_id: 'UC_FAKE_BLOCKED_CHANNEL') do |bc|
  bc.reason = '부적절한 언어 사용'
end
puts "✅ 차단 채널 예시 추가"

puts "\n🎯 테스트 완료! 로그인 정보:"
puts "📧 이메일: test_parent@example.com"
puts "🔑 비밀번호: password123"
puts "👶 자녀: #{test_child.name} (#{Date.current.year - test_child.birth_date.year}세)"
puts "📊 시청 기록: #{WatchHistory.where(child: test_child).count}개"
puts "✅ 안전 채널: #{test_child.allowed_channels.count}개"
puts "🚫 차단 채널: #{test_child.blocked_channels.count}개"

puts "\n🌐 브라우저에서 http://localhost:9000 접속 후 로그인하세요!"