#!/bin/bash
# Hive Docker Commands Reference
# Common commands for building and running Hive with Docker

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_step() {
    echo -e "${BLUE}==>${NC} ${GREEN}$1${NC}"
}

print_command() {
    echo -e "${YELLOW}$1${NC}"
}

# ============================================================================
# HELP MENU
# ============================================================================

show_help() {
    cat << EOF
Hive Docker Commands Reference

USAGE:
    ./docker-commands.sh [COMMAND] [OPTIONS]

COMMANDS:

  build              Build the production Docker image
  build:dev          Build the development Docker image
  run                Run a container interactively
  run:dev            Run development container
  run:agent NAME     Run a specific agent
  run:mcp            Run the MCP server
  compose:up         Start services with docker-compose
  compose:down       Stop services with docker-compose
  logs               Show container logs
  shell              Open shell in running container
  clean              Remove images and containers
  help               Show this help message

EXAMPLES:

  # Build and run production image
  ./docker-commands.sh build
  ./docker-commands.sh run

  # Development with code mounting
  ./docker-commands.sh build:dev
  ./docker-commands.sh run:dev

  # Run specific agent
  ./docker-commands.sh run:agent support_ticket_agent

  # Docker Compose
  ./docker-commands.sh compose:up
  ./docker-commands.sh compose:down

EOF
}

# ============================================================================
# BUILD COMMANDS
# ============================================================================

build_prod() {
    print_step "Building production image..."
    print_command "docker build -t hive:latest ."
    docker build -t hive:latest .
    echo -e "${GREEN}✓ Image built successfully${NC}"
    docker images | grep hive
}

build_dev() {
    print_step "Building development image..."
    print_command "docker build -f Dockerfile.dev -t hive:dev ."
    docker build -f Dockerfile.dev -t hive:dev .
    echo -e "${GREEN}✓ Dev image built successfully${NC}"
    docker images | grep hive
}

# ============================================================================
# RUN COMMANDS
# ============================================================================

run_prod() {
    print_step "Running production container..."
    print_command "docker run -it --env-file .env hive:latest"
    docker run -it --env-file .env hive:latest
}

run_dev() {
    print_step "Running development container with code mounting..."
    print_command "docker run -it --env-file .env -v \$(pwd):/app hive:dev"
    docker run -it \
        --env-file .env \
        -v "$(pwd)":/app \
        -p 4001:4001 \
        -p 8888:8888 \
        hive:dev
}

run_agent() {
    local agent_name=$1
    if [ -z "$agent_name" ]; then
        echo "Error: Please specify agent name"
        echo "Usage: ./docker-commands.sh run:agent AGENT_NAME"
        exit 1
    fi
    
    print_step "Running agent: $agent_name"
    print_command "docker run --env-file .env hive:latest bash -c 'PYTHONPATH=/app/core:/app/exports python -m $agent_name run'"
    
    docker run \
        --env-file .env \
        -v "$(pwd)"/exports:/app/exports \
        hive:latest \
        bash -c "PYTHONPATH=/app/core:/app/exports python -m $agent_name run"
}

run_mcp() {
    print_step "Running MCP server..."
    print_command "docker run -p 4001:4001 --env-file .env hive:latest python /app/tools/mcp_server.py"
    docker run \
        -p 4001:4001 \
        --env-file .env \
        hive:latest \
        python /app/tools/mcp_server.py
}

# ============================================================================
# DOCKER COMPOSE COMMANDS
# ============================================================================

compose_up() {
    print_step "Starting services with docker-compose..."
    print_command "docker-compose up -d"
    docker-compose up -d
    echo -e "${GREEN}✓ Services started${NC}"
    docker-compose ps
}

compose_down() {
    print_step "Stopping services with docker-compose..."
    print_command "docker-compose down"
    docker-compose down
    echo -e "${GREEN}✓ Services stopped${NC}"
}

# ============================================================================
# UTILITY COMMANDS
# ============================================================================

show_logs() {
    print_step "Showing logs..."
    print_command "docker-compose logs -f hive"
    docker-compose logs -f hive
}

open_shell() {
    local container_id=$(docker-compose ps -q hive)
    if [ -z "$container_id" ]; then
        echo "Error: No running Hive container found"
        exit 1
    fi
    print_step "Opening shell in container..."
    print_command "docker exec -it $container_id /bin/bash"
    docker exec -it "$container_id" /bin/bash
}

clean_docker() {
    print_step "Cleaning up Docker resources..."
    
    print_command "Stopping containers..."
    docker-compose down 2>/dev/null || true
    
    print_command "Removing images..."
    docker rmi hive:latest hive:dev 2>/dev/null || true
    
    echo -e "${GREEN}✓ Cleanup complete${NC}"
    docker images | grep hive || echo "No Hive images found"
}

# ============================================================================
# MAIN EXECUTION
# ============================================================================

main() {
    if [ $# -eq 0 ]; then
        show_help
        exit 0
    fi

    case "$1" in
        build)
            build_prod
            ;;
        build:dev)
            build_dev
            ;;
        run)
            build_prod
            run_prod
            ;;
        run:dev)
            build_dev
            run_dev
            ;;
        run:agent)
            run_agent "$2"
            ;;
        run:mcp)
            run_mcp
            ;;
        compose:up)
            compose_up
            ;;
        compose:down)
            compose_down
            ;;
        logs)
            show_logs
            ;;
        shell)
            open_shell
            ;;
        clean)
            clean_docker
            ;;
        help)
            show_help
            ;;
        *)
            echo "Unknown command: $1"
            show_help
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
