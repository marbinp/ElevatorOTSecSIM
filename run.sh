#!/bin/bash
# ╔══════════════════════════════════════════════════════════════════════════╗
# ║  ICS CYBER RESEARCH SIMULATION — MASTER RUN SCRIPT (v15)               ║
# ║  Usage: ./run.sh [scenario1|scenario2|both|stop|clean|nuke]           ║
# ╚══════════════════════════════════════════════════════════════════════════╝

set -e
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'

PROJ1="ics-scenario1"
PROJ2="ics-scenario2"
BUILD_VERSION="v15-1781893731"

print_banner() {
cat << 'BANNER'
 ___  ___  ___   _____ _                 _       _   _
|_ _|/ __|/ __| /  ___(_)_ __ ___  _   _| | __ _| |_(_) ___  _ __
 | || (__ \__ \ \ `--.| | '_ ` _ \| | | | |/ _` | __| |/ _ \| '_ \
 | || (__ /__) | `---. \ | | | | | | |_| | | (_| | |_| | (_) | | | |
|___|\___|____/ \____/|_|_| |_| |_|\__,_|_|\__,_|\__|_|\___/|_| |_|

    Elevator ICS Cyber Research Platform — Docker Simulation
    BUILD_VERSION: v15-1781893731
BANNER
}

# Force Docker to rebuild every layer by passing a unique build-arg
# This makes the BUILD_VERSION ARG in Dockerfile invalidate every layer below it.
BUILD_ARGS="--build-arg BUILD_VERSION=$BUILD_VERSION"

tail_assessment() {
    local CONTAINER=$1
    local WAITED=0
    echo -e "${CYAN}[*] Waiting for assessment container to start...${NC}"
    while [ $WAITED -lt 15 ]; do
        if docker inspect "$CONTAINER" >/dev/null 2>&1; then
            echo -e "${CYAN}[*] Tailing assessment logs (Ctrl+C to detach)...${NC}"
            docker logs -f "$CONTAINER" 2>&1 || true
            return 0
        fi
        sleep 1
        WAITED=$((WAITED + 1))
    done
    echo -e "${YELLOW}[!] Assessment container '$CONTAINER' not found after 15s${NC}"
}

wait_for_reports() {
    local DASHBOARD=$1
    local ASSESSMENT=$2
    local MAX_WAIT=180
    local ELAPSED=0
    echo -e "${YELLOW}[*] Waiting for assessment container to finish...${NC}"
    while [ $ELAPSED -lt $MAX_WAIT ]; do
        STATUS=$(docker inspect --format='{{.State.Status}}' "$ASSESSMENT" 2>/dev/null || echo "missing")
        if [ "$STATUS" = "exited" ]; then
            echo -e "\n${GREEN}[+] Assessment finished.${NC}"
            break
        fi
        sleep 5
        ELAPSED=$((ELAPSED + 5))
        echo -n "."
    done
    ELAPSED=0
    while [ $ELAPSED -lt 30 ]; do
        if docker exec "$DASHBOARD" sh -c 'ls /usr/share/nginx/html/index*.html 2>/dev/null' | grep -q index; then
            echo -e "${GREEN}[+] Dashboard ready.${NC}"
            return 0
        fi
        sleep 3
        ELAPSED=$((ELAPSED + 3))
    done
    echo -e "${YELLOW}[!] Report not yet visible in dashboard${NC}"
}

force_rebuild() {
    local PROJ=$1
    local COMPOSE_FILE=$2
    echo -e "${YELLOW}[*] Stopping any existing containers for $PROJ...${NC}"
    docker compose -p "$PROJ" -f "$COMPOSE_FILE" down -v 2>/dev/null || true
    echo -e "${YELLOW}[*] Removing all project images for $PROJ...${NC}"
    docker images --format '{{.Repository}}:{{.Tag}}' | grep "^$PROJ" | xargs -r docker rmi -f 2>/dev/null || true
    echo -e "${YELLOW}[*] Building $PROJ with --no-cache (BUILD_VERSION=$BUILD_VERSION)...${NC}"
    docker compose -p "$PROJ" -f "$COMPOSE_FILE" build --no-cache --pull $BUILD_ARGS
}

run_scenario1() {
    echo -e "\n${RED}════════════════════════════════════════════════════════${NC}"
    echo -e "${RED}  SCENARIO 1: UNSECURED ICS — No Firewall Protection${NC}"
    echo -e "${RED}════════════════════════════════════════════════════════${NC}"
    force_rebuild "$PROJ1" docker-compose.scenario1.yml
    docker compose -p "$PROJ1" -f docker-compose.scenario1.yml up -d
    echo -e "${GREEN}[+] Scenario 1 started. HMI: http://localhost:8080  Dash: http://localhost:9090${NC}"
    tail_assessment ics_assessment_s1
    wait_for_reports ics_dashboard_s1 ics_assessment_s1
}

run_scenario2() {
    echo -e "\n${GREEN}════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}  SCENARIO 2: SECURED ICS — Network Segmented + Hardened${NC}"
    echo -e "${GREEN}════════════════════════════════════════════════════════${NC}"
    force_rebuild "$PROJ2" docker-compose.scenario2.yml
    docker compose -p "$PROJ2" -f docker-compose.scenario2.yml up -d
    echo -e "${GREEN}[+] Scenario 2 started. HMI: https://localhost:8081  Dash: http://localhost:9091${NC}"
    tail_assessment ics_assessment_s2
    wait_for_reports ics_dashboard_s2 ics_assessment_s2
}

run_both() { run_scenario1; sleep 5; run_scenario2; }

stop_all() {
    docker compose -p "$PROJ1" -f docker-compose.scenario1.yml down 2>/dev/null || true
    docker compose -p "$PROJ2" -f docker-compose.scenario2.yml down 2>/dev/null || true
}

clean_all() {
    stop_all
    docker compose -p "$PROJ1" -f docker-compose.scenario1.yml down -v --rmi local 2>/dev/null || true
    docker compose -p "$PROJ2" -f docker-compose.scenario2.yml down -v --rmi local 2>/dev/null || true
}

nuke_all() {
    echo -e "${RED}[*] NUKE: removing ALL containers, images, volumes for this project${NC}"
    clean_all
    docker images --format '{{.Repository}}:{{.Tag}}' | grep -E "^(ics-scenario|ics-simulation)" | xargs -r docker rmi -f 2>/dev/null || true
    docker volume ls -q | grep -E "^(ics-scenario|ics-simulation)" | xargs -r docker volume rm -f 2>/dev/null || true
    docker builder prune -af 2>/dev/null || true
    echo -e "${GREEN}[+] Nuke complete. All Docker state for this project wiped.${NC}"
}

print_banner
case "${1:-help}" in
    scenario1|s1)   run_scenario1 ;;
    scenario2|s2)   run_scenario2 ;;
    both|all)       run_both      ;;
    stop)           stop_all      ;;
    clean)          clean_all     ;;
    nuke)           nuke_all      ;;
    *)
        echo -e "\n${CYAN}Usage: $0 [scenario1|scenario2|both|stop|clean|nuke]${NC}"
        echo -e "  ${YELLOW}nuke${NC}       — Remove ALL containers, images, volumes (use when stuck)"
        ;;
esac
