#!/bin/bash
#
# VxLAN Setup Script for VTEP 1 (bart via Tailscale)
# SDN Practicum - Bart Vink
#

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Configuration for Tailscale underlay
LOCAL_IP="100.94.31.38"
REMOTE_IP="100.118.213.57"
OVERLAY_IP="172.16.1.1/24"
VNI="100"
INTERFACE="tailscale0"
VXLAN_MTU="1230"

echo -e "${GREEN}=== VxLAN Setup Script for VTEP 1 (bart) ===${NC}"
echo "Local IP: $LOCAL_IP (Tailscale)"
echo "Remote IP: $REMOTE_IP (Hetzner Tailscale)"
echo "Overlay IP: $OVERLAY_IP"
echo "VNI: $VNI"
echo "Interface: $INTERFACE"
echo "MTU: $VXLAN_MTU"
echo ""

if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Please run as root (use sudo)${NC}"
    exit 1
fi

# Check connectivity
echo -e "${YELLOW}Testing connectivity to remote VTEP...${NC}"
if ping -c 3 -W 2 $REMOTE_IP > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Remote VTEP is reachable via Tailscale${NC}"
else
    echo -e "${RED}✗ Cannot reach remote VTEP at $REMOTE_IP${NC}"
    echo "Make sure Tailscale is running on both endpoints"
    exit 1
fi

# Remove existing VxLAN if present
if ip link show vxlan100 > /dev/null 2>&1; then
    echo -e "${YELLOW}Removing existing vxlan100...${NC}"
    ip link del vxlan100
fi

# Create VxLAN
echo -e "${YELLOW}Creating VxLAN interface...${NC}"
ip link add vxlan100 type vxlan \
    id $VNI \
    local $LOCAL_IP \
    remote $REMOTE_IP \
    dstport 4789 \
    dev $INTERFACE

ip link set vxlan100 mtu $VXLAN_MTU
ip link set vxlan100 up
ip addr add $OVERLAY_IP dev vxlan100

echo ""
echo -e "${GREEN}=== VxLAN Interface Created Successfully! ===${NC}"
echo ""

# Show configuration
echo -e "${YELLOW}Configuration Details:${NC}"
ip -d link show vxlan100
echo ""
ip addr show vxlan100
echo ""

echo -e "${GREEN}Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. Run the setup script on VTEP 2 (Hetzner)"
echo "2. Test connectivity: ping 172.16.1.2"
echo ""
echo "To remove VxLAN interface: sudo ip link del vxlan100"
