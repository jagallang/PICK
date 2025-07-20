#!/bin/bash

# PICK 애플리케이션 모니터링 스크립트
# 사용법: ./scripts/monitor.sh [옵션]

# 색상 코드
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# 함수: 서비스 상태 확인
check_services() {
    echo -e "${BLUE}=== Docker Compose 서비스 상태 ===${NC}"
    docker-compose ps
    echo
}

# 함수: 시스템 리소스 확인
check_resources() {
    echo -e "${BLUE}=== 시스템 리소스 사용량 ===${NC}"
    
    # Docker 컨테이너 리소스 사용량
    echo -e "${CYAN}Docker 컨테이너 리소스:${NC}"
    docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}"
    echo
    
    # 디스크 사용량
    echo -e "${CYAN}디스크 사용량:${NC}"
    df -h | grep -E "(Filesystem|/dev/)"
    echo
}

# 함수: 애플리케이션 헬스체크
check_health() {
    echo -e "${BLUE}=== 애플리케이션 헬스체크 ===${NC}"
    
    services=(
        "http://localhost:3000:웹 애플리케이션"
        "http://localhost:3000/up:헬스체크 엔드포인트"
    )
    
    for service in "${services[@]}"; do
        IFS=':' read -r url name <<< "$service"
        
        if curl -f -s "$url" > /dev/null 2>&1; then
            echo -e "${GREEN}✓ $name - 정상${NC}"
        else
            echo -e "${RED}✗ $name - 오류${NC}"
        fi
    done
    echo
}

# 함수: 데이터베이스 상태 확인
check_database() {
    echo -e "${BLUE}=== 데이터베이스 상태 ===${NC}"
    
    if docker-compose exec -T db pg_isready -U pick > /dev/null 2>&1; then
        echo -e "${GREEN}✓ PostgreSQL - 정상${NC}"
        
        # 데이터베이스 크기 확인
        db_size=$(docker-compose exec -T db psql -U pick -d pick_production -t -c "SELECT pg_size_pretty(pg_database_size('pick_production'));" 2>/dev/null | xargs || echo "N/A")
        echo -e "${CYAN}  데이터베이스 크기: $db_size${NC}"
        
        # 연결 수 확인
        connections=$(docker-compose exec -T db psql -U pick -d pick_production -t -c "SELECT count(*) FROM pg_stat_activity;" 2>/dev/null | xargs || echo "N/A")
        echo -e "${CYAN}  활성 연결 수: $connections${NC}"
    else
        echo -e "${RED}✗ PostgreSQL - 오류${NC}"
    fi
    echo
}

# 함수: Redis 상태 확인
check_redis() {
    echo -e "${BLUE}=== Redis 상태 ===${NC}"
    
    if docker-compose exec -T redis redis-cli ping > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Redis - 정상${NC}"
        
        # Redis 메모리 사용량
        memory_usage=$(docker-compose exec -T redis redis-cli info memory | grep used_memory_human | cut -d: -f2 | tr -d '\r' || echo "N/A")
        echo -e "${CYAN}  메모리 사용량: $memory_usage${NC}"
        
        # Redis 키 개수
        key_count=$(docker-compose exec -T redis redis-cli dbsize 2>/dev/null || echo "N/A")
        echo -e "${CYAN}  저장된 키 개수: $key_count${NC}"
    else
        echo -e "${RED}✗ Redis - 오류${NC}"
    fi
    echo
}

# 함수: 로그 확인
check_logs() {
    echo -e "${BLUE}=== 최근 에러 로그 ===${NC}"
    
    # 웹 서비스 에러 로그
    echo -e "${CYAN}웹 서비스 에러 (최근 10개):${NC}"
    docker-compose logs --tail=10 web 2>/dev/null | grep -i error || echo "에러 없음"
    echo
    
    # Sidekiq 에러 로그
    echo -e "${CYAN}Sidekiq 에러 (최근 10개):${NC}"
    docker-compose logs --tail=10 sidekiq 2>/dev/null | grep -i error || echo "에러 없음"
    echo
}

# 함수: Sidekiq 큐 상태 확인
check_sidekiq() {
    echo -e "${BLUE}=== Sidekiq 큐 상태 ===${NC}"
    
    if docker-compose ps sidekiq | grep -q "Up"; then
        echo -e "${GREEN}✓ Sidekiq - 실행 중${NC}"
        
        # 큐 정보는 실제 Sidekiq 웹 UI나 Redis를 통해 확인 가능
        echo -e "${CYAN}  자세한 정보: http://localhost:3000/sidekiq (개발 환경)${NC}"
    else
        echo -e "${RED}✗ Sidekiq - 중지됨${NC}"
    fi
    echo
}

# 함수: 네트워크 상태 확인
check_network() {
    echo -e "${BLUE}=== 네트워크 상태 ===${NC}"
    
    # 포트 확인
    ports=(3000 5432 6379)
    
    for port in "${ports[@]}"; do
        if lsof -i :$port > /dev/null 2>&1; then
            echo -e "${GREEN}✓ 포트 $port - 사용 중${NC}"
        else
            echo -e "${YELLOW}○ 포트 $port - 사용 안함${NC}"
        fi
    done
    echo
}

# 함수: 백업 상태 확인
check_backups() {
    echo -e "${BLUE}=== 백업 상태 ===${NC}"
    
    if [ -d "./backups" ]; then
        backup_count=$(ls -1 ./backups/backup_*.sql 2>/dev/null | wc -l)
        echo -e "${CYAN}백업 파일 개수: $backup_count${NC}"
        
        if [ $backup_count -gt 0 ]; then
            latest_backup=$(ls -t ./backups/backup_*.sql 2>/dev/null | head -1)
            backup_date=$(stat -f "%Sm" -t "%Y-%m-%d %H:%M:%S" "$latest_backup" 2>/dev/null || echo "알 수 없음")
            echo -e "${CYAN}최신 백업: $(basename "$latest_backup") ($backup_date)${NC}"
        fi
    else
        echo -e "${YELLOW}백업 디렉토리가 없습니다.${NC}"
    fi
    echo
}

# 함수: 요약 정보 출력
show_summary() {
    echo -e "${BLUE}=== 요약 ===${NC}"
    
    # 전체 상태 체크
    all_good=true
    
    # 핵심 서비스 확인
    if ! docker-compose ps | grep -q "Up.*web"; then
        all_good=false
    fi
    
    if ! docker-compose ps | grep -q "Up.*db"; then
        all_good=false
    fi
    
    if ! curl -f -s http://localhost:3000/up > /dev/null 2>&1; then
        all_good=false
    fi
    
    if [ "$all_good" = true ]; then
        echo -e "${GREEN}✓ 시스템 전체 상태: 정상${NC}"
    else
        echo -e "${RED}✗ 시스템 전체 상태: 문제 있음${NC}"
    fi
    
    echo -e "${CYAN}애플리케이션 URL: http://localhost:3000${NC}"
    echo -e "${CYAN}모니터링 실행: watch -n 5 ./scripts/monitor.sh --summary${NC}"
    echo
}

# 함수: 도움말
show_help() {
    echo "PICK 애플리케이션 모니터링 스크립트"
    echo
    echo "사용법: $0 [옵션]"
    echo
    echo "옵션:"
    echo "  --summary    요약 정보만 표시"
    echo "  --services   서비스 상태만 표시"
    echo "  --health     헬스체크만 실행"
    echo "  --logs       로그만 확인"
    echo "  --help       이 도움말 표시"
    echo
}

# 메인 함수
main() {
    case "${1:-}" in
        --summary)
            show_summary
            ;;
        --services)
            check_services
            ;;
        --health)
            check_health
            ;;
        --logs)
            check_logs
            ;;
        --help)
            show_help
            ;;
        *)
            echo -e "${BLUE}"
            echo "================================================"
            echo "         PICK 애플리케이션 모니터링"
            echo "         $(date '+%Y-%m-%d %H:%M:%S')"
            echo "================================================"
            echo -e "${NC}"
            
            check_services
            check_health
            check_database
            check_redis
            check_sidekiq
            check_resources
            check_network
            check_backups
            check_logs
            show_summary
            ;;
    esac
}

# 스크립트 실행
main "$@"