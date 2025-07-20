#!/bin/bash

# PICK 애플리케이션 배포 스크립트
# 사용법: ./scripts/deploy.sh [환경] [옵션]
# 예시: ./scripts/deploy.sh production --rebuild

set -e  # 에러 발생 시 스크립트 중단

# 색상 코드
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 함수: 로그 출력
log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')] $1${NC}"
}

warn() {
    echo -e "${YELLOW}[WARNING] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR] $1${NC}"
    exit 1
}

# 함수: 사전 요구사항 확인
check_requirements() {
    log "사전 요구사항 확인 중..."
    
    # Docker 확인
    if ! command -v docker &> /dev/null; then
        error "Docker가 설치되지 않았습니다."
    fi
    
    # Docker Compose 확인
    if ! command -v docker-compose &> /dev/null; then
        error "Docker Compose가 설치되지 않았습니다."
    fi
    
    # .env 파일 확인
    if [ ! -f ".env" ]; then
        warn ".env 파일이 없습니다. .env.example을 복사하여 .env 파일을 생성해주세요."
        read -p "계속하시겠습니까? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
    
    log "사전 요구사항 확인 완료 ✓"
}

# 함수: 환경 변수 확인
check_env_vars() {
    log "환경 변수 확인 중..."
    
    required_vars=(
        "SECRET_KEY_BASE"
        "DATABASE_URL"
        "YOUTUBE_API_KEY"
    )
    
    missing_vars=()
    
    for var in "${required_vars[@]}"; do
        if [ -z "${!var}" ] && ! grep -q "^${var}=" .env 2>/dev/null; then
            missing_vars+=("$var")
        fi
    done
    
    if [ ${#missing_vars[@]} -ne 0 ]; then
        error "다음 환경 변수가 설정되지 않았습니다: ${missing_vars[*]}"
    fi
    
    log "환경 변수 확인 완료 ✓"
}

# 함수: 백업 생성
create_backup() {
    log "데이터베이스 백업 생성 중..."
    
    backup_dir="./backups"
    mkdir -p "$backup_dir"
    
    backup_file="$backup_dir/backup_$(date +%Y%m%d_%H%M%S).sql"
    
    if docker-compose ps db | grep -q "Up"; then
        docker-compose exec -T db pg_dump -U pick pick_production > "$backup_file"
        log "백업 생성 완료: $backup_file ✓"
    else
        warn "데이터베이스가 실행되지 않아 백업을 건너뜁니다."
    fi
}

# 함수: 이미지 빌드
build_images() {
    log "Docker 이미지 빌드 중..."
    
    if [ "$REBUILD" = true ]; then
        log "전체 재빌드 진행..."
        docker-compose build --no-cache
    else
        docker-compose build
    fi
    
    log "이미지 빌드 완료 ✓"
}

# 함수: 서비스 시작
start_services() {
    log "서비스 시작 중..."
    
    # 데이터베이스와 Redis 먼저 시작
    docker-compose up -d db redis
    
    log "데이터베이스와 Redis 시작 대기 중..."
    sleep 10
    
    # 웹 서비스와 Sidekiq 시작
    docker-compose up -d web sidekiq
    
    log "모든 서비스 시작 완료 ✓"
}

# 함수: 데이터베이스 마이그레이션
run_migrations() {
    log "데이터베이스 마이그레이션 실행 중..."
    
    # 웹 컨테이너가 준비될 때까지 대기
    max_attempts=30
    attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if docker-compose exec -T web rails db:version > /dev/null 2>&1; then
            break
        fi
        
        log "웹 서비스 준비 대기 중... ($attempt/$max_attempts)"
        sleep 5
        ((attempt++))
    done
    
    if [ $attempt -gt $max_attempts ]; then
        error "웹 서비스가 준비되지 않았습니다."
    fi
    
    # 마이그레이션 실행
    docker-compose exec -T web rails db:migrate
    
    # 시드 데이터 실행 (프로덕션에서는 주의)
    if [ "$ENVIRONMENT" = "development" ]; then
        docker-compose exec -T web rails db:seed
    fi
    
    log "데이터베이스 마이그레이션 완료 ✓"
}

# 함수: 헬스체크
health_check() {
    log "애플리케이션 헬스체크 중..."
    
    max_attempts=20
    attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f http://localhost:3000/up > /dev/null 2>&1; then
            log "헬스체크 성공 ✓"
            return 0
        fi
        
        log "헬스체크 대기 중... ($attempt/$max_attempts)"
        sleep 3
        ((attempt++))
    done
    
    error "헬스체크 실패 - 애플리케이션이 정상적으로 시작되지 않았습니다."
}

# 함수: 정리 작업
cleanup() {
    log "정리 작업 진행 중..."
    
    # 사용하지 않는 Docker 이미지 정리
    docker image prune -f
    
    # 오래된 백업 파일 정리 (30일 이상)
    find ./backups -name "backup_*.sql" -mtime +30 -delete 2>/dev/null || true
    
    log "정리 작업 완료 ✓"
}

# 함수: 상태 확인
show_status() {
    log "서비스 상태 확인..."
    
    echo -e "\n${BLUE}Docker Compose 서비스 상태:${NC}"
    docker-compose ps
    
    echo -e "\n${BLUE}애플리케이션 URL:${NC}"
    echo "http://localhost:3000"
    
    echo -e "\n${BLUE}로그 확인:${NC}"
    echo "docker-compose logs -f web"
    echo "docker-compose logs -f sidekiq"
    
    echo -e "\n${BLUE}서비스 중지:${NC}"
    echo "docker-compose down"
}

# 메인 함수
main() {
    echo -e "${BLUE}"
    echo "================================================"
    echo "         PICK 애플리케이션 배포 스크립트"
    echo "================================================"
    echo -e "${NC}"
    
    # 인수 파싱
    ENVIRONMENT=${1:-development}
    REBUILD=false
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --rebuild)
                REBUILD=true
                shift
                ;;
            --no-backup)
                NO_BACKUP=true
                shift
                ;;
            --help)
                echo "사용법: $0 [환경] [옵션]"
                echo "환경: development (기본값), production"
                echo "옵션:"
                echo "  --rebuild    전체 재빌드"
                echo "  --no-backup  백업 건너뛰기"
                echo "  --help       도움말 표시"
                exit 0
                ;;
            *)
                shift
                ;;
        esac
    done
    
    log "배포 환경: $ENVIRONMENT"
    
    # 배포 단계 실행
    check_requirements
    check_env_vars
    
    if [ "$NO_BACKUP" != true ]; then
        create_backup
    fi
    
    build_images
    start_services
    run_migrations
    health_check
    cleanup
    show_status
    
    echo -e "\n${GREEN}"
    echo "================================================"
    echo "           배포가 성공적으로 완료되었습니다!"
    echo "================================================"
    echo -e "${NC}"
}

# 스크립트 실행
main "$@"