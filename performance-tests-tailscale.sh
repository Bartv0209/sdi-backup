#!/bin/bash
#
# VxLAN Performance Testing Script (Tailscale Version)
# Run this on VTEP 1 (bart) after both VTEPs are configured
#

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
REMOTE_OVERLAY_IP="172.16.1.2"
REMOTE_UNDERLAY_IP="100.118.213.57"
LOCAL_UNDERLAY_IP="100.94.31.38"
OUTPUT_DIR="$HOME/vxlan-test-results"

echo -e "${GREEN}=== VxLAN Performance Testing Suite ===${NC}"
echo -e "${BLUE}Test results will be saved to: $OUTPUT_DIR${NC}"
echo ""

# Create output directory
mkdir -p "$OUTPUT_DIR"
cd "$OUTPUT_DIR"

# Test 1: Basic Connectivity
echo -e "${YELLOW}[1/6] Testing basic connectivity...${NC}"
echo "=== Overlay Network Connectivity Test ===" | tee connectivity-test.txt
echo "Testing: bart (172.16.1.1) -> Hetzner (172.16.1.2)" | tee -a connectivity-test.txt
echo "" | tee -a connectivity-test.txt
if ping -c 10 $REMOTE_OVERLAY_IP | tee -a connectivity-test.txt; then
    echo -e "${GREEN}✓ Connectivity test passed${NC}"
else
    echo -e "${RED}✗ Connectivity test failed${NC}"
    exit 1
fi
echo "" | tee -a connectivity-test.txt

# Test 2: Latency Comparison
echo -e "${YELLOW}[2/6] Measuring latency (overlay vs underlay)...${NC}"
echo "=== Latency Test - Overlay Network ===" | tee latency-comparison.txt
echo "Testing: 172.16.1.1 -> 172.16.1.2 (VxLAN overlay)" | tee -a latency-comparison.txt
echo "" | tee -a latency-comparison.txt
ping -c 100 $REMOTE_OVERLAY_IP | tee -a latency-comparison.txt
echo "" | tee -a latency-comparison.txt
echo "=== Latency Test - Underlay Network (Tailscale) ===" | tee -a latency-comparison.txt
echo "Testing: 100.94.31.38 -> 100.118.213.57 (Tailscale)" | tee -a latency-comparison.txt
echo "" | tee -a latency-comparison.txt
ping -c 100 $REMOTE_UNDERLAY_IP | tee -a latency-comparison.txt
echo -e "${GREEN}✓ Latency tests completed${NC}"
echo ""

# Test 3: MTU Verification
echo -e "${YELLOW}[3/6] Verifying MTU configuration...${NC}"
echo "=== MTU Verification Tests ===" | tee mtu-test.txt
echo "Note: Tailscale MTU is 1280, so VxLAN MTU is 1230 (1280-50)" | tee -a mtu-test.txt
echo "" | tee -a mtu-test.txt
echo "Testing with 1202 bytes (1230 MTU - 28 ICMP/IP headers):" | tee -a mtu-test.txt
if ping -M do -s 1202 -c 5 $REMOTE_OVERLAY_IP 2>&1 | tee -a mtu-test.txt; then
    echo -e "${GREEN}✓ 1202 bytes: SUCCESS${NC}" | tee -a mtu-test.txt
else
    echo -e "${RED}✗ 1202 bytes: FAILED${NC}" | tee -a mtu-test.txt
fi
echo "" | tee -a mtu-test.txt

echo "Testing with 1252 bytes (should fail/fragment):" | tee -a mtu-test.txt
if ping -M do -s 1252 -c 5 $REMOTE_OVERLAY_IP 2>&1 | tee -a mtu-test.txt; then
    echo -e "${YELLOW}⚠ 1252 bytes: Unexpected success${NC}" | tee -a mtu-test.txt
else
    echo -e "${GREEN}✓ 1252 bytes: Failed as expected (exceeds MTU)${NC}" | tee -a mtu-test.txt
fi
echo -e "${GREEN}✓ MTU verification completed${NC}"
echo ""

# Test 4: Traceroute Analysis
echo -e "${YELLOW}[4/6] Running traceroute analysis...${NC}"
echo "=== Traceroute - Overlay Network ===" | tee traceroute-analysis.txt
traceroute $REMOTE_OVERLAY_IP 2>&1 | tee -a traceroute-analysis.txt
echo "" | tee -a traceroute-analysis.txt
echo "=== Traceroute - Underlay Network (Tailscale) ===" | tee -a traceroute-analysis.txt
traceroute $REMOTE_UNDERLAY_IP 2>&1 | tee -a traceroute-analysis.txt
echo -e "${GREEN}✓ Traceroute analysis completed${NC}"
echo ""

# Test 5: Wait for iperf3 server
echo -e "${YELLOW}[5/6] Bandwidth testing with iperf3...${NC}"
echo -e "${BLUE}IMPORTANT: Make sure iperf3 server is running on VTEP 2:${NC}"
echo -e "${BLUE}  ssh to Hetzner VM and run: iperf3 -s -B 172.16.1.2${NC}"
echo ""
read -p "Press Enter when iperf3 server is ready..."

# Check if iperf3 is installed
if ! command -v iperf3 > /dev/null 2>&1; then
    echo -e "${YELLOW}iperf3 not found. Attempting to install...${NC}"
    if command -v apt > /dev/null 2>&1; then
        sudo apt update && sudo apt install -y iperf3
    else
        echo -e "${RED}Cannot install iperf3. Please install manually.${NC}"
        exit 1
    fi
fi

# TCP Bandwidth Test
echo "=== iperf3 TCP Bandwidth Test ===" | tee iperf-tcp.txt
echo "Testing: bart -> Hetzner (172.16.1.2)" | tee -a iperf-tcp.txt
echo "" | tee -a iperf-tcp.txt
if iperf3 -c $REMOTE_OVERLAY_IP -t 30 -i 5 2>&1 | tee -a iperf-tcp.txt; then
    echo -e "${GREEN}✓ TCP bandwidth test completed${NC}"
else
    echo -e "${RED}✗ TCP bandwidth test failed (is server running?)${NC}"
fi
echo ""

# UDP Bandwidth Test
echo "=== iperf3 UDP Bandwidth Test ===" | tee iperf-udp.txt
echo "Testing: bart -> Hetzner UDP 50Mbps target" | tee -a iperf-udp.txt
echo "" | tee -a iperf-udp.txt
if iperf3 -c $REMOTE_OVERLAY_IP -u -b 50M -t 30 2>&1 | tee -a iperf-udp.txt; then
    echo -e "${GREEN}✓ UDP bandwidth test completed${NC}"
else
    echo -e "${RED}✗ UDP bandwidth test failed${NC}"
fi
echo ""

# Reverse TCP Test
echo "=== iperf3 Reverse TCP Test ===" | tee iperf-reverse.txt
echo "Testing: Hetzner -> bart (reverse)" | tee -a iperf-reverse.txt
echo "" | tee -a iperf-reverse.txt
if iperf3 -c $REMOTE_OVERLAY_IP -R -t 30 2>&1 | tee -a iperf-reverse.txt; then
    echo -e "${GREEN}✓ Reverse TCP test completed${NC}"
else
    echo -e "${RED}✗ Reverse TCP test failed${NC}"
fi
echo ""

# Test 6: Network Statistics
echo -e "${YELLOW}[6/6] Collecting network statistics...${NC}"
echo "=== VxLAN Interface Statistics ===" | tee network-stats.txt
ip -s link show vxlan100 | tee -a network-stats.txt
echo "" | tee -a network-stats.txt
echo "=== VxLAN Interface Details ===" | tee -a network-stats.txt
ip -d link show vxlan100 | tee -a network-stats.txt
echo "" | tee -a network-stats.txt
echo "=== ARP/Neighbor Table ===" | tee -a network-stats.txt
ip neigh show | tee -a network-stats.txt
echo "" | tee -a network-stats.txt
echo "=== Routing Table ===" | tee -a network-stats.txt
ip route show | tee -a network-stats.txt
echo "" | tee -a network-stats.txt
echo "=== Tailscale Status ===" | tee -a network-stats.txt
tailscale status | tee -a network-stats.txt
echo -e "${GREEN}✓ Network statistics collected${NC}"
echo ""

# Summary
echo -e "${GREEN}=== All Tests Completed! ===${NC}"
echo ""
echo "Test results saved in: $OUTPUT_DIR"
echo ""
echo "Files created:"
ls -lh "$OUTPUT_DIR"
echo ""
echo -e "${BLUE}Next steps:${NC}"
echo "1. Review all test results"
echo "2. Take screenshots of key outputs"
echo "3. Optional: Capture VxLAN traffic with tcpdump"
echo "4. Compile results into portfolio document"
echo ""
echo -e "${YELLOW}Optional: Capture VxLAN packets (requires sudo):${NC}"
echo "  sudo tcpdump -i tailscale0 'port 4789' -c 50 -w vxlan-capture.pcap"
echo "  sudo tcpdump -r vxlan-capture.pcap -vv > vxlan-packets.txt"
