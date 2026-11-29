 #!/bin/bash

# ==========================================
# (User Check)
# ==========================================
REQ_USER="root"

if [ "$(id -u)" -ne 0 ]; then
    echo -e "\033[0;31m[ERROR] This script must be run as ${REQ_USER} (or with sudo)!\033[0m"
    exit 1
fi

# ==========================================
# ==========================================
CONTAINER_NAME="weblogic14-java21"

# Colors
RED='\033[0;31m'
YELLOW='\033[0;33m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

is_running() {
    [ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER_NAME" 2>/dev/null)" = "true" ]
}

container_exists() {
    docker inspect "$CONTAINER_NAME" >/dev/null 2>&1
}

start() {
    if ! container_exists; then
        echo -e "${RED}[ERROR] Container '${CONTAINER_NAME}' not found!${NC}"
        exit 1
    fi

    if is_running; then
        echo -e "${YELLOW}[INFO] WebLogic container '${CONTAINER_NAME}' is already running.${NC}"
        exit 0
    fi

    echo -e "${BLUE}[INFO] Starting WebLogic container (${CONTAINER_NAME})...${NC}"
    docker start "$CONTAINER_NAME" >/dev/null
    sleep 3

    if is_running; then
        echo -e "${GREEN}[OK] WebLogic container started successfully.${NC}"
    else
        echo -e "${RED}[ERROR] Failed to start WebLogic container.${NC}"
        exit 1
    fi
}

stop() {
    if ! is_running; then
        echo -e "${YELLOW}[INFO] WebLogic container is already stopped.${NC}"
        exit 0
    fi

    echo -e "${BLUE}[INFO] Gracefully stopping WebLogic container (up to 30s)...${NC}"
    docker stop -t 30 "$CONTAINER_NAME" >/dev/null
    echo -e "${GREEN}[OK] WebLogic container stopped.${NC}"
}

restart() {
    echo -e "${BLUE}[INFO] Restarting WebLogic container...${NC}"
    docker restart -t 30 "$CONTAINER_NAME" >/dev/null
    echo -e "${GREEN}[OK] WebLogic restarted.${NC}"
}

status() {
    if ! container_exists; then
        echo -e "${RED}[ERROR] Container '${CONTAINER_NAME}' does not exist.${NC}"
        exit 3
    fi

    if is_running; then
        local health
        health=$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$CONTAINER_NAME")
        
        echo -e "${GREEN}[RUNNING] WebLogic is UP (Health: ${health})${NC}\n"
        docker ps --filter "name=^/${CONTAINER_NAME}$" --format "table {{.ID}}\t{{.Status}}\t{{.Ports}}"
        
        echo -e "\n--- Resource Consumption ---"
        docker stats --no-stream "$CONTAINER_NAME" --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}\t{{.NetIO}}"
    else
        echo -e "${RED}[STOPPED] WebLogic container is not running.${NC}"
        exit 3
    fi
}

log() {
    if ! container_exists; then
        echo -e "${RED}[ERROR] Container '${CONTAINER_NAME}' not found.${NC}"
        exit 1
    fi
    echo -e "${GREEN}[INFO] Streaming WebLogic logs (Ctrl+C to exit)...${NC}"
    docker logs -f --tail 100 "$CONTAINER_NAME"
}

console() {
    docker exec -it "$CONTAINER_NAME" bash
}

# ==========================================
# Dispatcher
# ==========================================
case "$1" in
    start)   start ;;
    stop)    stop ;;
    restart) restart ;;
    status)  status ;;
    log)     log ;;
    bash|sh) console ;;
    *)
        echo "Usage: $0 ( start | stop | restart | status | log | bash )"
        exit 1
        ;;
esac

