# PICK 배포 가이드

## 📋 사전 요구사항

### 필수 소프트웨어
- Docker 및 Docker Compose
- PostgreSQL 15+
- Redis 7+
- Ruby 3.4.4 (로컬 개발시)

### 필수 API 키
- YouTube Data API v3 키 (Google Cloud Console에서 발급)

## 🚀 배포 방법

### 1. 환경 변수 설정

먼저 `.env` 파일을 생성하세요:

```bash
cp .env.example .env
```

`.env` 파일에서 다음 값들을 설정하세요:

```env
# 데이터베이스 설정
DATABASE_URL=postgresql://pick:your_db_password@localhost/pick_production
POSTGRES_PASSWORD=your_secure_db_password

# YouTube API 설정
YOUTUBE_API_KEY=your_youtube_api_key_here

# Rails 보안 키
SECRET_KEY_BASE=your_secret_key_base_here
DEVISE_SECRET_KEY=your_devise_secret_key_here

# 도메인 설정
ALLOWED_HOSTS=yourdomain.com,www.yourdomain.com
APP_HOST=https://yourdomain.com

# Redis 설정
REDIS_URL=redis://localhost:6379/0
```

### 2. 보안 키 생성

Rails 보안 키들을 생성하세요:

```bash
# SECRET_KEY_BASE 생성
rails secret

# DEVISE_SECRET_KEY 생성  
rails secret
```

### 3. Docker Compose로 배포

```bash
# 이미지 빌드 및 컨테이너 시작
docker-compose up -d

# 데이터베이스 마이그레이션 (최초 1회)
docker-compose exec web rails db:migrate

# 초기 데이터 생성 (최초 1회)
docker-compose exec web rails db:seed

# 로그 확인
docker-compose logs -f web
```

### 4. 서비스 상태 확인

```bash
# 모든 서비스 상태 확인
docker-compose ps

# 웹 서비스 로그 확인
docker-compose logs web

# Sidekiq 작업 큐 확인
docker-compose logs sidekiq

# 헬스체크
curl http://localhost:3000/up
```

## 🔧 로컬 개발 환경

### 1. 의존성 설치

```bash
# Ruby 의존성
bundle install

# 데이터베이스 설정
rails db:create
rails db:migrate
rails db:seed

# Redis 및 Sidekiq 시작 (별도 터미널)
redis-server
bundle exec sidekiq

# Rails 서버 시작
rails server
```

### 2. 개발 서버 접속

- 메인 사이트: http://localhost:3000
- 관리자 페이지: http://localhost:3000/admin
- Sidekiq 모니터링: http://localhost:3000/sidekiq (개발 환경에서만)

## 🌐 Production 배포

### 1. Heroku 배포

```bash
# Heroku CLI 설치 후
heroku create pick-education-app
heroku addons:create heroku-postgresql:mini
heroku addons:create heroku-redis:mini

# 환경 변수 설정
heroku config:set YOUTUBE_API_KEY=your_api_key
heroku config:set RAILS_ENV=production
heroku config:set RAILS_SERVE_STATIC_FILES=true

# 배포
git push heroku main

# 데이터베이스 마이그레이션
heroku run rails db:migrate
heroku run rails db:seed
```

### 2. DigitalOcean/AWS/GCP 배포

```bash
# 서버에 코드 배포
git clone https://github.com/your-username/pick.git
cd pick

# 환경 설정
cp .env.example .env
# .env 파일 수정

# Docker Compose로 배포
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d

# SSL 인증서 설정 (Let's Encrypt)
sudo certbot --nginx -d yourdomain.com
```

## 📊 모니터링 및 유지보수

### 1. 로그 모니터링

```bash
# 애플리케이션 로그
docker-compose logs -f web

# 데이터베이스 로그
docker-compose logs -f db

# Redis 로그
docker-compose logs -f redis

# Sidekiq 작업 큐 로그
docker-compose logs -f sidekiq
```

### 2. 백업

```bash
# 데이터베이스 백업
docker-compose exec db pg_dump -U pick pick_production > backup_$(date +%Y%m%d).sql

# 업로드된 파일 백업
docker-compose exec web tar -czf storage_backup_$(date +%Y%m%d).tar.gz /rails/storage
```

### 3. 정기 작업

```bash
# 주간 데이터베이스 정리
docker-compose exec web rails runner "
  # 오래된 로그 정리
  ActiveRecord::Base.logger.info 'Cleaning old logs...'
  
  # 사용하지 않는 파일 정리
  ActiveStorage::Blob.unattached.where('created_at < ?', 1.week.ago).find_each(&:purge)
"

# 채널 정보 업데이트 (일일)
docker-compose exec web rails runner "
  Channel.approved.find_each do |channel|
    ChannelAnalysisJob.perform_later(channel.id)
  end
"
```

## 🔒 보안 설정

### 1. 방화벽 설정

```bash
# UFW 방화벽 설정 (Ubuntu)
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
```

### 2. SSL/TLS 설정

```nginx
# /etc/nginx/sites-available/pick
server {
    listen 443 ssl http2;
    server_name yourdomain.com;
    
    ssl_certificate /etc/letsencrypt/live/yourdomain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/yourdomain.com/privkey.pem;
    
    location / {
        proxy_pass http://localhost:3000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

### 3. 정기 보안 업데이트

```bash
# 시스템 패키지 업데이트
sudo apt update && sudo apt upgrade -y

# Docker 이미지 업데이트
docker-compose pull
docker-compose up -d

# SSL 인증서 갱신
sudo certbot renew
```

## 🚨 문제 해결

### 1. 일반적인 문제들

**데이터베이스 연결 오류**
```bash
# 데이터베이스 상태 확인
docker-compose exec db pg_isready -U pick

# 연결 정보 확인
docker-compose exec web rails runner "puts ActiveRecord::Base.connection.current_database"
```

**Redis 연결 오류**
```bash
# Redis 상태 확인
docker-compose exec redis redis-cli ping

# Redis 연결 테스트
docker-compose exec web rails runner "puts Redis.new.ping"
```

**YouTube API 오류**
```bash
# API 키 확인
docker-compose exec web rails runner "puts Rails.application.config.youtube_api_key"

# API 호출 테스트
docker-compose exec web rails runner "
  service = YoutubeService.new
  puts service.fetch_channel_info('UCcdwLMPsaU2ezNSJU1nFoBQ')
"
```

### 2. 성능 최적화

```bash
# 데이터베이스 인덱스 최적화
docker-compose exec web rails runner "
  ActiveRecord::Base.connection.execute('ANALYZE;')
  ActiveRecord::Base.connection.execute('REINDEX DATABASE pick_production;')
"

# 캐시 정리
docker-compose exec web rails runner "Rails.cache.clear"
docker-compose exec redis redis-cli FLUSHDB
```

## 📞 지원

문제가 발생하면 다음을 확인하세요:

1. 로그 파일 (`docker-compose logs`)
2. 환경 변수 설정 (`.env` 파일)
3. 네트워크 연결 상태
4. 디스크 용량 및 메모리 사용량

추가 지원이 필요하면 GitHub Issues에 문의하세요.