#!/usr/bin/env bash
set -euo pipefail

# ====================================================================
# DOCKER SWARM SETUP SCRIPT
# Portfolio 2 - Lesson 9: Docker Swarm met 3 managers
# ====================================================================

# Node configuration
declare -A NODES=(
  [pve1]="10.24.27.150"
  [pve2]="10.24.27.151"
  [pve3]="10.24.27.152"
)

CTID=150
SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() {
  echo -e "${GREEN}[INFO]${NC} $*"
}

log_error() {
  echo -e "${RED}[ERROR]${NC} $*" >&2
}

log_warn() {
  echo -e "${YELLOW}[WARN]${NC} $*"
}

# Check if Docker is running in all containers
check_docker() {
  log_info "Checking Docker installation on all nodes..."
  
  for node in pve1 pve2 pve3; do
    local ip="${NODES[$node]}"
    
    if pct exec $CTID -- docker info &>/dev/null; then
      log_info "✓ Docker is running on $node ($ip)"
    else
      log_error "✗ Docker is not running on $node ($ip)"
      exit 1
    fi
  done
}

# Leave any existing swarm
cleanup_swarm() {
  log_info "Cleaning up any existing swarm configuration..."
  
  for node in pve1 pve2 pve3; do
    local ip="${NODES[$node]}"
    
    if [ "$node" == "pve1" ]; then
      # Local
      pct exec $CTID -- docker swarm leave --force 2>/dev/null || true
    else
      # Remote via container IP
      pct exec $CTID -- ssh $SSH_OPTS root@$ip docker swarm leave --force 2>/dev/null || true
    fi
    
    log_info "✓ Cleaned $node"
  done
}

# Setup SSH keys if needed
setup_ssh() {
  log_info "Setting up SSH connectivity between containers..."
  
  # Generate SSH key on pve1 if not exists
  pct exec $CTID -- bash -c '
    if [ ! -f /root/.ssh/id_rsa ]; then
      ssh-keygen -t rsa -b 2048 -N "" -f /root/.ssh/id_rsa
    fi
  '
  
  # Get public key
  PUBKEY=$(pct exec $CTID -- cat /root/.ssh/id_rsa.pub)
  
  # Copy to other nodes
  for node in pve2 pve3; do
    local ip="${NODES[$node]}"
    
    # Add to authorized_keys
    pct exec $CTID -- ssh $SSH_OPTS root@$ip "mkdir -p /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys"
    
    # Test connection
    if pct exec $CTID -- ssh $SSH_OPTS root@$ip hostname &>/dev/null; then
      log_info "✓ SSH to $node ($ip) configured"
    else
      log_warn "SSH to $node ($ip) may need manual setup"
    fi
  done
}

# Initialize swarm on first node
init_swarm() {
  local manager_ip="${NODES[pve1]}"
  
  log_info "Initializing Docker Swarm on pve1 ($manager_ip)..."
  
  pct exec $CTID -- docker swarm init --advertise-addr $manager_ip
  
  log_info "✓ Swarm initialized on pve1"
}

# Get join tokens
get_tokens() {
  log_info "Getting swarm join tokens..."
  
  MANAGER_TOKEN=$(pct exec $CTID -- docker swarm join-token manager -q)
  WORKER_TOKEN=$(pct exec $CTID -- docker swarm join-token worker -q)
  
  log_info "Manager token: ${MANAGER_TOKEN:0:20}..."
  log_info "Worker token: ${WORKER_TOKEN:0:20}..."
}

# Join additional managers
join_managers() {
  local manager_ip="${NODES[pve1]}"
  
  log_info "Adding pve2 and pve3 as swarm managers..."
  
  for node in pve2 pve3; do
    local ip="${NODES[$node]}"
    
    log_info "Joining $node ($ip) to swarm as manager..."
    
    pct exec $CTID -- ssh $SSH_OPTS root@$ip \
      "docker swarm join --token $MANAGER_TOKEN ${manager_ip}:2377"
    
    log_info "✓ $node joined as manager"
    sleep 2
  done
}

# Verify swarm status
verify_swarm() {
  log_info "Verifying swarm status..."
  
  echo ""
  log_info "Swarm Nodes:"
  pct exec $CTID -- docker node ls
  
  echo ""
  log_info "Node details:"
  for node in pve1 pve2 pve3; do
    echo "--- $node ---"
    if [ "$node" == "pve1" ]; then
      pct exec $CTID -- docker info | grep -A5 "Swarm:"
    else
      local ip="${NODES[$node]}"
      pct exec $CTID -- ssh $SSH_OPTS root@$ip docker info | grep -A5 "Swarm:"
    fi
  done
}

# Deploy demo service
deploy_demo() {
  log_info "Deploying demo service to swarm..."
  
  pct exec $CTID -- docker service create \
    --name web-demo \
    --replicas 3 \
    --publish 8888:80 \
    nginx:alpine
  
  sleep 5
  
  log_info "Service status:"
  pct exec $CTID -- docker service ls
  pct exec $CTID -- docker service ps web-demo
}

# Main execution
main() {
  log_info "==========================================="
  log_info "SDI-Cloud Portfolio 2 - Lesson 9"
  log_info "Docker Swarm Setup (3 Managers)"
  log_info "==========================================="
  echo ""
  
  check_docker
  echo ""
  
  cleanup_swarm
  echo ""
  
  setup_ssh
  echo ""
  
  init_swarm
  echo ""
  
  get_tokens
  echo ""
  
  join_managers
  echo ""
  
  verify_swarm
  echo ""
  
  deploy_demo
  echo ""
  
  log_info "==========================================="
  log_info "SWARM SETUP COMPLETE!"
  log_info "==========================================="
  echo ""
  echo "Swarm has been configured with 3 manager nodes:"
  echo "  - pve1 (${NODES[pve1]}) - Leader"
  echo "  - pve2 (${NODES[pve2]}) - Manager"
  echo "  - pve3 (${NODES[pve3]}) - Manager"
  echo ""
  echo "Demo service 'web-demo' is running with 3 replicas"
  echo "Access it at: http://10.24.27.150:8888"
  echo ""
  echo "Useful commands:"
  echo "  pct exec $CTID -- docker node ls"
  echo "  pct exec $CTID -- docker service ls"
  echo "  pct exec $CTID -- docker service ps web-demo"
  echo "  pct exec $CTID -- docker service scale web-demo=5"
  echo ""
}

# Run main function
main "$@"
