#!/usr/bin/env bash
set -euo pipefail

# ====================================================================
# AUTOMATED DOCKER LXC DEPLOYMENT SCRIPT
# Portfolio 2 - Lesson 4: Geautomatiseerde Docker installatie
# ====================================================================

# ====== NETWORK & ENV ======
BRIDGE="vmbr0"               
CIDR_PREFIX="10.24.27"       
GW="${CIDR_PREFIX}.1"        
NETMASK="/24"                
NAMESERVER="1.1.1.1"         
FIREWALL="1"
RATE_MBPS="0"                # 0 = unlimited

# ====== PROXMOX / TEMPLATE ======
TEMPLATE="local:vztmpl/debian-12-standard_12.12-1_amd64.tar.zst"
STORAGE="local-lvm"          
ROOTFS_SIZE="12"             # GiB
MEM_MB=2048
CORES=2
UNPRIV=0                     # privileged (required for Docker in LXC)
HOSTNAME_PREFIX="docker"

# ====== NODES ======
declare -A NODES=(
  [pve1]=10.24.27.2
  [pve2]=10.24.27.3
  [pve3]=10.24.27.4
)

# Starting values for CTIDs and IPs
declare -A CTIDS=(
  [pve1]=150
  [pve2]=150
  [pve3]=150
)

declare -A CTIPS=(
  [pve1]="${CIDR_PREFIX}.150"
  [pve2]="${CIDR_PREFIX}.151"
  [pve3]="${CIDR_PREFIX}.152"
)

SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"

# ====== FUNCTIONS ======
log_info() {
  echo "[$(date +'%Y-%m-%d %H:%M:%S')] [INFO] $*"
}

log_error() {
  echo "[$(date +'%Y-%m-%d %H:%M:%S')] [ERROR] $*" >&2
}

log_success() {
  echo "[$(date +'%Y-%m-%d %H:%M:%S')] [SUCCESS] $*"
}

ssh_or_die() {
  local name="$1" ip="$2"
  if ssh $SSH_OPTS -o BatchMode=yes -o ConnectTimeout=3 root@"$ip" true 2>/dev/null; then
    log_success "$name ($ip) is reachable via SSH"
  else
    log_error "$name ($ip) is NOT reachable via SSH. Stop."
    exit 1
  fi
}

find_free_ctid() {
  local start="$1"
  local ctid="$start"
  while pct status "$ctid" >/dev/null 2>&1; do
    log_info "CTID $ctid is in use, trying next..."
    ctid=$((ctid+1))
  done
  echo "$ctid"
}

find_free_ip() {
  local base="$1" start="$2"
  local ip="${base}.${start}"
  local last_octet="$start"
  while ping -c1 -W1 "$ip" >/dev/null 2>&1; do
    log_info "IP $ip is in use, trying next..."
    last_octet=$((last_octet+1))
    ip="${base}.${last_octet}"
  done
  echo "$ip"
}

create_or_start_local() {
  local node="$1"
  local ctid="$2"
  local ipaddr="$3"
  local host="${HOSTNAME_PREFIX}-${node}"

  log_info "$node: creating CT $ctid (${host}) with IP ${ipaddr}${NETMASK}…"
  
  pct create "$ctid" "$TEMPLATE" \
    -hostname "$host" \
    -memory "$MEM_MB" \
    -cores "$CORES" \
    -rootfs "${STORAGE}:${ROOTFS_SIZE}" \
    -net0 "name=eth0,bridge=${BRIDGE},ip=${ipaddr}${NETMASK},gw=${GW},firewall=${FIREWALL},rate=${RATE_MBPS}" \
    -features "nesting=1,keyctl=1" \
    -unprivileged "$UNPRIV" \
    -nameserver "$NAMESERVER" \
    -onboot 1
    
  sleep 2
  pct start "$ctid" || true
  sleep 5
  
  log_success "Container $ctid created and started"
}

install_docker_local() {
  local ctid="$1"
  log_info "Installing Docker inside CT $ctid (local)…"
  
  pct exec "$ctid" -- bash -lc '
    set -e
    echo "nameserver '"$NAMESERVER"'" > /etc/resolv.conf || true
    
    # Update and install prerequisites
    apt-get update -o Acquire::Retries=3
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
      apt-transport-https \
      ca-certificates \
      curl \
      gnupg \
      lsb-release
    
    # Install Docker
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
      docker.io \
      docker-compose \
      docker-compose-v2
    
    # Enable and start Docker
    systemctl enable --now docker
    
    # Verify installation
    docker --version
    docker compose version || docker-compose --version || true
    
    echo "Docker installation complete"
  '
  
  log_success "Docker ready in CT $ctid"
}

create_or_start_remote() {
  local node="$1"
  local ipnode="$2"
  local ctid="$3"
  local ipaddr="$4"
  local host="${HOSTNAME_PREFIX}-${node}"

  log_info "$node: creating CT $ctid (${host}) via SSH to ${ipnode}…"
  
  ssh $SSH_OPTS "root@${ipnode}" bash -s <<EOF
set -euo pipefail
pct create "$ctid" "$TEMPLATE" \
  -hostname "$host" \
  -memory "$MEM_MB" \
  -cores "$CORES" \
  -rootfs "${STORAGE}:${ROOTFS_SIZE}" \
  -net0 "name=eth0,bridge=${BRIDGE},ip=${ipaddr}${NETMASK},gw=${GW},firewall=${FIREWALL},rate=${RATE_MBPS}" \
  -features "nesting=1,keyctl=1" \
  -unprivileged "$UNPRIV" \
  -nameserver "$NAMESERVER" \
  -onboot 1

sleep 2
pct start "$ctid" || true
sleep 5
echo "Container $ctid created on $node"
EOF
  
  log_success "Container $ctid created on $node"
}

install_docker_remote() {
  local ipnode="$1"
  local ctid="$2"
  
  log_info "Installing Docker on remote node ${ipnode} in CT ${ctid}…"
  
  ssh $SSH_OPTS "root@${ipnode}" bash -s <<EOF
set -euo pipefail
pct exec "$ctid" -- bash -lc '
  set -e
  echo "nameserver ${NAMESERVER}" > /etc/resolv.conf || true
  
  # Update and install prerequisites
  apt-get update -o Acquire::Retries=3
  DEBIAN_FRONTEND=noninteractive apt-get install -y \
    apt-transport-https \
    ca-certificates \
    curl \
    gnupg \
    lsb-release
  
  # Install Docker
  DEBIAN_FRONTEND=noninteractive apt-get install -y \
    docker.io \
    docker-compose \
    docker-compose-v2
  
  # Enable and start Docker
  systemctl enable --now docker
  
  # Verify
  docker --version
  docker compose version || docker-compose --version || true
  
  echo "Docker installation complete"
'
EOF
  
  log_success "Docker ready in CT $ctid on $ipnode"
}

# ====== MAIN ======
main() {
  log_info "========================================="
  log_info "SDI-Cloud Portfolio 2 - Lesson 4"
  log_info "Automated Docker LXC Deployment"
  log_info "========================================="
  
  # Check SSH connectivity
  log_info "Checking SSH reachability of all nodes..."
  for node in pve1 pve2 pve3; do
    ssh_or_die "$node" "${NODES[$node]}"
  done
  log_success "All nodes reachable via SSH"
  
  # Find free CTIDs and IPs
  log_info "Finding free CTIDs and IPs..."
  for node in pve1 pve2 pve3; do
    local_ctid=$(find_free_ctid "${CTIDS[$node]}")
    local_ip=$(find_free_ip "$CIDR_PREFIX" "$(echo "${CTIPS[$node]}" | cut -d. -f4)")
    CTIDS[$node]="$local_ctid"
    CTIPS[$node]="$local_ip"
    log_info "$node will get CTID ${CTIDS[$node]} and IP ${CTIPS[$node]}"
  done
  
  # Deploy pve1 locally
  log_info "========================================="
  log_info "Provisioning pve1 (local)"
  log_info "========================================="
  create_or_start_local "pve1" "${CTIDS[pve1]}" "${CTIPS[pve1]}"
  install_docker_local "${CTIDS[pve1]}"
  
  # Deploy pve2 via SSH
  log_info "========================================="
  log_info "Provisioning pve2 (remote)"
  log_info "========================================="
  create_or_start_remote "pve2" "${NODES[pve2]}" "${CTIDS[pve2]}" "${CTIPS[pve2]}"
  install_docker_remote "${NODES[pve2]}" "${CTIDS[pve2]}"
  
  # Deploy pve3 via SSH
  log_info "========================================="
  log_info "Provisioning pve3 (remote)"
  log_info "========================================="
  create_or_start_remote "pve3" "${NODES[pve3]}" "${CTIDS[pve3]}" "${CTIPS[pve3]}"
  install_docker_remote "${NODES[pve3]}" "${CTIDS[pve3]}"
  
  # Summary
  log_info "========================================="
  log_success "DEPLOYMENT COMPLETE!"
  log_info "========================================="
  echo ""
  echo "Docker Containers:"
  echo "  pve1: CT ${CTIDS[pve1]} @ ${CTIPS[pve1]}"
  echo "  pve2: CT ${CTIDS[pve2]} @ ${CTIPS[pve2]}"
  echo "  pve3: CT ${CTIDS[pve3]} @ ${CTIPS[pve3]}"
  echo ""
  echo "Test Docker installation:"
  echo "  pct exec ${CTIDS[pve1]} -- docker --version"
  echo "  ssh root@${NODES[pve2]} pct exec ${CTIDS[pve2]} -- docker --version"
  echo "  ssh root@${NODES[pve3]} pct exec ${CTIDS[pve3]} -- docker --version"
  echo ""
}

# Run main function
main "$@"
