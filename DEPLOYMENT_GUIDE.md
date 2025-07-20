# PICK 배포 가이드 📚

## 🎯 배포 옵션

### 1. 클라우드 플랫폼 배포 (추천)

#### A. Heroku (가장 쉬운 방법) 🌟
```bash
# 1. Heroku CLI 설치
# macOS: brew install heroku/brew/heroku
# Windows: https://devcenter.heroku.com/articles/heroku-cli

# 2. Heroku 로그인
heroku login

# 3. 애플리케이션 생성
heroku create pick-education-app

# 4. 애드온 추가
heroku addons:create heroku-postgresql:mini
heroku addons:create heroku-redis:mini

# 5. 환경 변수 설정
heroku config:set YOUTUBE_API_KEY=your_actual_api_key_here
heroku config:set RAILS_ENV=production
heroku config:set RAILS_SERVE_STATIC_FILES=true

# 6. 배포
git add .
git commit -m "Ready for Heroku deployment"
git push heroku main

# 7. 데이터베이스 설정
heroku run rails db:migrate
heroku run rails db:seed

# 8. 앱 열기
heroku open
```

**비용**: 무료 (Hobby 플랜) ~ $7/월

#### B. Railway (현대적인 대안) ⚡
```bash
# 1. Railway CLI 설치
npm install -g @railway/cli

# 2. 로그인 및 프로젝트 생성
railway login
railway init

# 3. 환경 변수 설정 (Railway 대시보드에서)
# - YOUTUBE_API_KEY
# - DATABASE_URL (자동 생성)
# - REDIS_URL (자동 생성)

# 4. 배포
railway up
```

**비용**: $5/월부터

#### C. Render (Docker 지원) 🐳
```yaml
# render.yaml
services:
  - type: web
    name: pick-web
    env: ruby
    buildCommand: "./bin/rails assets:precompile"
    startCommand: "./bin/rails server"
    envVars:
      - key: YOUTUBE_API_KEY
        value: your_api_key
      - key: DATABASE_URL
        fromDatabase:
          name: pick-db
          property: connectionString
```

### 2. VPS 서버 배포 (직접 관리)

#### A. DigitalOcean Droplet
```bash
# 1. Droplet 생성 (Ubuntu 22.04, $6/월)
# 2. 서버 접속
ssh root@your_server_ip

# 3. Docker 설치
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
sudo usermod -aG docker $USER

# 4. Docker Compose 설치
sudo curl -L "https://github.com/docker/compose/releases/download/v2.23.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# 5. 애플리케이션 복사
git clone https://github.com/your-username/pick.git
cd pick

# 6. 환경 설정
cp .env.example .env
# .env 파일 편집 (실제 값 입력)

# 7. SSL 인증서 설정 (Let's Encrypt)
sudo apt install certbot python3-certbot-nginx
sudo certbot --nginx -d yourdomain.com

# 8. 배포 실행
./scripts/deploy.sh production
```

#### B. AWS EC2
```bash
# 1. EC2 인스턴스 생성 (t3.micro, Ubuntu)
# 2. 보안 그룹 설정 (포트 80, 443, 22 열기)
# 3. 위의 DigitalOcean과 동일한 과정
```

### 3. 간단한 로컬 프로덕션 테스트

```bash
# 1. 프로덕션 환경 변수 설정
cp .env.example .env.production
# 실제 값 입력

# 2. Docker로 프로덕션 배포
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d

# 3. 도메인 설정 없이 테스트
# http://localhost:3000 접속
```

## 🔧 배포 전 체크리스트

### 필수 환경 변수
```bash
# YouTube API 키 (Google Cloud Console에서 발급)
YOUTUBE_API_KEY=AIzaSyC...

# 데이터베이스 URL
DATABASE_URL=postgresql://username:password@hostname:5432/database

# 보안 키들 (rails secret으로 생성)
SECRET_KEY_BASE=생성된_키
DEVISE_SECRET_KEY=생성된_키

# 도메인 설정
ALLOWED_HOSTS=yourdomain.com,www.yourdomain.com
APP_HOST=https://yourdomain.com
```

### YouTube API 키 발급 방법
1. [Google Cloud Console](https://console.cloud.google.com/) 접속
2. 새 프로젝트 생성 또는 기존 프로젝트 선택
3. "API 및 서비스" → "라이브러리" → "YouTube Data API v3" 활성화
4. "사용자 인증 정보" → "사용자 인증 정보 만들기" → "API 키"
5. 생성된 API 키를 복사

## 🚀 추천 배포 순서

### 초보자용 (Heroku)
```bash
# 1단계: Heroku 배포
./scripts/heroku-deploy.sh

# 2단계: 도메인 연결 (선택사항)
heroku domains:add yourdomain.com
```

### 경험자용 (VPS)
```bash
# 1단계: 서버 준비
./scripts/server-setup.sh

# 2단계: 애플리케이션 배포
./scripts/deploy.sh production

# 3단계: 모니터링 설정
./scripts/monitor.sh
```

## 📊 배포 후 확인사항

### 1. 헬스체크
```bash
curl https://yourdomain.com/up
# 응답: 200 OK
```

### 2. 주요 페이지 확인
- 메인 페이지: https://yourdomain.com
- 채널 목록: https://yourdomain.com/channels
- 커뮤니티: https://yourdomain.com/community_posts
- 관리자: https://yourdomain.com/admin

### 3. 기능 테스트
- 사용자 회원가입/로그인
- 채널 검색
- 커뮤니티 게시글 작성
- 관리자 승인 프로세스

## 🔒 보안 설정

### SSL 인증서 (Let's Encrypt)
```bash
# Nginx와 함께 사용
sudo certbot --nginx -d yourdomain.com -d www.yourdomain.com

# 자동 갱신 설정
sudo crontab -e
# 추가: 0 12 * * * /usr/bin/certbot renew --quiet
```

### 방화벽 설정
```bash
# UFW 설정 (Ubuntu)
sudo ufw allow 22/tcp  # SSH
sudo ufw allow 80/tcp  # HTTP
sudo ufw allow 443/tcp # HTTPS
sudo ufw enable
```

## 📈 모니터링 및 로그

### 애플리케이션 모니터링
```bash
# 실시간 모니터링
watch -n 5 ./scripts/monitor.sh --summary

# 로그 확인
docker-compose logs -f web
docker-compose logs -f sidekiq
```

### 에러 추적 (선택사항)
- [Sentry](https://sentry.io) 연동
- [New Relic](https://newrelic.com) APM

## 💰 비용 예상

| 플랫폼 | 월 비용 | 특징 |
|--------|---------|------|
| Heroku Hobby | $7 | 가장 쉬움, 자동 관리 |
| Railway | $5 | 현대적, GitHub 연동 |
| Render | $7 | Docker 지원 |
| DigitalOcean | $6 | 직접 관리, 유연함 |
| AWS EC2 | $3.50+ | 확장성 좋음 |

## 🆘 문제 해결

### 일반적인 문제들
1. **데이터베이스 연결 오류**
   ```bash
   # 연결 테스트
   docker-compose exec web rails runner "puts ActiveRecord::Base.connection.current_database"
   ```

2. **YouTube API 오류**
   ```bash
   # API 키 확인
   docker-compose exec web rails runner "puts Rails.application.config.youtube_api_key"
   ```

3. **메모리 부족**
   - 서버 사양 업그레이드
   - Redis 메모리 최적화

### 지원 요청
- GitHub Issues: 프로젝트 관련 문제
- Discord/Slack: 실시간 도움

---

**🎉 축하합니다! PICK 애플리케이션이 성공적으로 배포되었습니다!**