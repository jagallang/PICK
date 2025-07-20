#!/bin/bash

# PICK Heroku 배포 스크립트
# 사용법: ./scripts/heroku-deploy.sh [앱이름]

set -e

# 색상 코드
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date '+%H:%M:%S')] $1${NC}"
}

warn() {
    echo -e "${YELLOW}[WARNING] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR] $1${NC}"
    exit 1
}

# Heroku CLI 확인
check_heroku() {
    log "Heroku CLI 확인 중..."
    
    if ! command -v heroku &> /dev/null; then
        error "Heroku CLI가 설치되지 않았습니다. 설치 방법:
macOS: brew install heroku/brew/heroku
Windows: https://devcenter.heroku.com/articles/heroku-cli"
    fi
    
    # 로그인 확인
    if ! heroku auth:whoami &> /dev/null; then
        log "Heroku 로그인이 필요합니다..."
        heroku login
    fi
    
    log "Heroku CLI 확인 완료 ✓"
}

# 앱 생성 또는 확인
setup_app() {
    APP_NAME=${1:-pick-education-$(date +%s)}
    
    log "Heroku 앱 설정 중: $APP_NAME"
    
    # 앱이 이미 존재하는지 확인
    if heroku apps:info $APP_NAME &> /dev/null; then
        log "기존 앱 '$APP_NAME' 사용"
    else
        log "새 앱 '$APP_NAME' 생성 중..."
        heroku create $APP_NAME
    fi
    
    # Git remote 추가
    if ! git remote get-url heroku &> /dev/null; then
        heroku git:remote -a $APP_NAME
    fi
    
    log "앱 설정 완료: https://$APP_NAME.herokuapp.com"
}

# 애드온 설정
setup_addons() {
    log "Heroku 애드온 설정 중..."
    
    # PostgreSQL
    if ! heroku addons | grep -q heroku-postgresql; then
        log "PostgreSQL 애드온 추가 중..."
        heroku addons:create heroku-postgresql:mini
    else
        log "PostgreSQL 애드온 이미 존재"
    fi
    
    # Redis
    if ! heroku addons | grep -q heroku-redis; then
        log "Redis 애드온 추가 중..."
        heroku addons:create heroku-redis:mini
    else
        log "Redis 애드온 이미 존재"
    fi
    
    log "애드온 설정 완료 ✓"
}

# 환경 변수 설정
setup_config() {
    log "환경 변수 설정 중..."
    
    # YouTube API 키 입력받기
    if [ -z "${YOUTUBE_API_KEY}" ]; then
        echo -e "${YELLOW}YouTube API 키를 입력해주세요:${NC}"
        echo "발급 방법: https://console.cloud.google.com → API 및 서비스 → YouTube Data API v3"
        read -p "API 키: " YOUTUBE_API_KEY
        
        if [ -z "${YOUTUBE_API_KEY}" ]; then
            warn "API 키가 입력되지 않았습니다. 나중에 설정해주세요."
            YOUTUBE_API_KEY="your_youtube_api_key_here"
        fi
    fi
    
    # 환경 변수 설정
    heroku config:set \
        YOUTUBE_API_KEY="$YOUTUBE_API_KEY" \
        RAILS_ENV=production \
        RAILS_SERVE_STATIC_FILES=true \
        RAILS_LOG_TO_STDOUT=true \
        FORCE_SSL=true
    
    # SECRET_KEY_BASE는 Heroku가 자동 생성하므로 설정하지 않음
    
    log "환경 변수 설정 완료 ✓"
}

# 코드 배포
deploy_code() {
    log "코드 배포 중..."
    
    # Git 상태 확인
    if [ -n "$(git status --porcelain)" ]; then
        log "변경사항을 커밋하는 중..."
        git add .
        git commit -m "Deploy to Heroku - $(date '+%Y-%m-%d %H:%M:%S')" || true
    fi
    
    # Heroku에 푸시
    log "Heroku에 코드 푸시 중... (시간이 걸릴 수 있습니다)"
    git push heroku main
    
    log "코드 배포 완료 ✓"
}

# 데이터베이스 설정
setup_database() {
    log "데이터베이스 마이그레이션 실행 중..."
    
    # 마이그레이션 실행
    heroku run rails db:migrate
    
    # 시드 데이터 (선택사항)
    echo -e "${YELLOW}시드 데이터를 로드하시겠습니까? (y/N):${NC}"
    read -p "" -n 1 -r
    echo
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        log "시드 데이터 로드 중..."
        heroku run rails db:seed
    fi
    
    log "데이터베이스 설정 완료 ✓"
}

# 배포 확인
verify_deployment() {
    log "배포 확인 중..."
    
    # 앱 URL 가져오기
    APP_URL=$(heroku apps:info --json | grep -o '"web_url":"[^"]*' | cut -d'"' -f4)
    
    # 헬스체크
    max_attempts=10
    attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "${APP_URL}up" > /dev/null 2>&1; then
            log "헬스체크 성공 ✓"
            break
        fi
        
        log "헬스체크 대기 중... ($attempt/$max_attempts)"
        sleep 10
        ((attempt++))
    done
    
    if [ $attempt -gt $max_attempts ]; then
        warn "헬스체크 실패 - 수동으로 확인이 필요합니다."
    fi
    
    # 로그 확인
    echo -e "${BLUE}최근 로그 확인:${NC}"
    heroku logs --tail=20
    
    log "배포 확인 완료 ✓"
}

# 배포 완료 정보
show_info() {
    APP_URL=$(heroku apps:info --json | grep -o '"web_url":"[^"]*' | cut -d'"' -f4)
    
    echo -e "\n${GREEN}🎉 배포 완료! 🎉${NC}\n"
    echo -e "${BLUE}애플리케이션 URL:${NC} $APP_URL"
    echo -e "${BLUE}관리자 페이지:${NC} ${APP_URL}admin"
    echo -e "${BLUE}로그 확인:${NC} heroku logs --tail"
    echo -e "${BLUE}앱 열기:${NC} heroku open"
    echo -e "${BLUE}설정 확인:${NC} heroku config"
    
    echo -e "\n${YELLOW}다음 단계:${NC}"
    echo "1. 애플리케이션 접속하여 기능 테스트"
    echo "2. 관리자 계정 생성 (회원가입 후 DB에서 role을 admin으로 변경)"
    echo "3. YouTube API 키가 올바른지 확인"
    echo "4. 도메인 연결 (선택사항): heroku domains:add yourdomain.com"
    
    # 앱 자동으로 열기
    echo -e "\n${YELLOW}앱을 브라우저에서 여시겠습니까? (Y/n):${NC}"
    read -p "" -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Nn]$ ]]; then
        heroku open
    fi
}

# 메인 함수
main() {
    echo -e "${BLUE}"
    echo "================================================"
    echo "         PICK Heroku 배포 스크립트"
    echo "================================================"
    echo -e "${NC}"
    
    # 배포 과정
    check_heroku
    setup_app "$1"
    setup_addons
    setup_config
    deploy_code
    setup_database
    verify_deployment
    show_info
}

# 에러 처리
trap 'error "배포 중 오류가 발생했습니다. heroku logs로 확인해보세요."' ERR

# 스크립트 실행
main "$@"