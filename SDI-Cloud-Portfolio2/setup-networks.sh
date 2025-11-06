#!/usr/bin/env bash
set -euo pipefail

# ====================================================================
# MYSQL MULTI-SUBNET SETUP SCRIPT
# Portfolio 2 - Opdracht 2: Docker Networking
# ====================================================================

echo "==========================================="
echo "SDI-Cloud Portfolio 2 - Opdracht 2"
echo "MySQL Multi-Subnet Configuration"
echo "==========================================="
echo ""

# Deploy the compose stack
echo "📦 Deploying MySQL containers in separate subnets..."
docker compose -f docker-compose-mysql.yml up -d

echo ""
echo "⏳ Waiting for MySQL containers to be healthy..."
sleep 10

# Show network configuration
echo ""
echo "==========================================="
echo "🌐 Network Configuration"
echo "==========================================="
echo ""

echo "Networks:"
docker network ls | grep -E "subnet|proxmox|NETWORK"

echo ""
echo "Network Details:"
echo ""
echo "--- Subnet 1 (172.20.0.0/24) ---"
docker network inspect opdracht2_subnet1 --format='{{range .Containers}}{{.Name}}: {{.IPv4Address}}{{"\n"}}{{end}}'

echo ""
echo "--- Subnet 2 (172.21.0.0/24) ---"
docker network inspect opdracht2_subnet2 --format='{{range .Containers}}{{.Name}}: {{.IPv4Address}}{{"\n"}}{{end}}'

echo ""
echo "--- Proxmox Network (172.22.0.0/24) ---"
docker network inspect opdracht2_proxmox_net --format='{{range .Containers}}{{.Name}}: {{.IPv4Address}}{{"\n"}}{{end}}'

# Test connectivity
echo ""
echo "==========================================="
echo "🧪 Connectivity Tests"
echo "==========================================="
echo ""

echo "Test 1: Can test-client reach MySQL in subnet1?"
if docker exec test-client ping -c 3 -W 2 172.20.0.10 >/dev/null 2>&1; then
  echo "✅ SUCCESS: Can reach mysql-subnet1 (172.20.0.10)"
else
  echo "❌ FAILED: Cannot reach mysql-subnet1"
fi

echo ""
echo "Test 2: Can test-client reach MySQL in subnet2?"
if docker exec test-client ping -c 3 -W 2 172.21.0.10 >/dev/null 2>&1; then
  echo "✅ SUCCESS: Can reach mysql-subnet2 (172.21.0.10)"
else
  echo "❌ FAILED: Cannot reach mysql-subnet2"
fi

echo ""
echo "Test 3: Can MySQL servers reach each other?"
echo "Note: By default, they CANNOT because they're in different subnets."
echo "This is by design for security isolation."
echo ""

# Check if mysql-subnet1 can reach mysql-subnet2
if docker exec mysql-subnet1 ping -c 3 -W 2 172.21.0.10 >/dev/null 2>&1; then
  echo "✅ mysql-subnet1 CAN reach mysql-subnet2 (172.21.0.10)"
else
  echo "❌ mysql-subnet1 CANNOT reach mysql-subnet2 (172.21.0.10)"
  echo "   This is expected - containers in different Docker networks are isolated"
fi

echo ""
echo "Test 4: Can Proxmox host reach MySQL containers?"
echo ""

# Get container IP on host-accessible network
MYSQL1_PROXMOX_IP=$(docker inspect mysql-subnet1 --format='{{range .NetworkSettings.Networks}}{{if eq .NetworkID}}{{.IPAddress}}{{end}}{{end}}' || echo "N/A")
HOST_IP=$(hostname -I | awk '{print $1}')

echo "Proxmox host IP: $HOST_IP"
echo "Attempting to connect to MySQL containers via exposed ports..."
echo ""

# Test MySQL connection via port 3306
if nc -zv $HOST_IP 3306 2>&1 | grep -q succeeded; then
  echo "✅ Port 3306 (mysql-subnet1) is accessible from Proxmox host"
else
  echo "❌ Port 3306 is not accessible"
fi

# Test MySQL connection via port 3307
if nc -zv $HOST_IP 3307 2>&1 | grep -q succeeded; then
  echo "✅ Port 3307 (mysql-subnet2) is accessible from Proxmox host"
else
  echo "❌ Port 3307 is not accessible"
fi

# Install MySQL client in test container if needed
echo ""
echo "Test 5: Database connectivity test"
echo ""

docker exec test-client sh -c '
  apk add --no-cache mysql-client >/dev/null 2>&1
  
  echo "Testing MySQL connection to subnet1..."
  if mysql -h 172.20.0.10 -u user1 -ppassword1 -e "SELECT \"Connection to subnet1 successful!\" as Result;" 2>/dev/null; then
    echo "✅ Successfully connected to mysql-subnet1"
  else
    echo "❌ Failed to connect to mysql-subnet1"
  fi
  
  echo ""
  echo "Testing MySQL connection to subnet2..."
  if mysql -h 172.21.0.10 -u user2 -ppassword2 -e "SELECT \"Connection to subnet2 successful!\" as Result;" 2>/dev/null; then
    echo "✅ Successfully connected to mysql-subnet2"
  else
    echo "❌ Failed to connect to mysql-subnet2"
  fi
'

# Demonstrate cross-subnet communication (if needed)
echo ""
echo "==========================================="
echo "🔧 Enabling Cross-Subnet Communication"
echo "==========================================="
echo ""

echo "To allow MySQL servers to communicate with each other,"
echo "we need to connect them to a common network."
echo ""
read -p "Connect MySQL servers via common network? (y/N): " -n 1 -r
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
  echo "Connecting mysql-subnet1 to subnet2..."
  docker network connect opdracht2_subnet2 mysql-subnet1
  
  echo "Testing connection..."
  sleep 2
  
  if docker exec mysql-subnet1 ping -c 3 -W 2 172.21.0.10 >/dev/null 2>&1; then
    echo "✅ SUCCESS: mysql-subnet1 can now reach mysql-subnet2!"
  else
    echo "❌ Connection still failed"
  fi
  
  echo ""
  echo "To disconnect: docker network disconnect opdracht2_subnet2 mysql-subnet1"
fi

# Summary
echo ""
echo "==========================================="
echo "📊 Summary"
echo "==========================================="
echo ""
echo "Configuration:"
echo "  • MySQL Server 1: 172.20.0.10 (subnet1) - Port 3306"
echo "  • MySQL Server 2: 172.21.0.10 (subnet2) - Port 3307"
echo "  • Test Client: Connected to all networks"
echo ""
echo "Access from Proxmox host:"
echo "  mysql -h $(hostname -I | awk '{print $1}') -P 3306 -u user1 -ppassword1"
echo "  mysql -h $(hostname -I | awk '{print $1}') -P 3307 -u user2 -ppassword2"
echo ""
echo "Key Learnings:"
echo "  ✅ Docker networks provide isolation by default"
echo "  ✅ Containers in different networks cannot communicate"
echo "  ✅ Multi-network containers can bridge networks"
echo "  ✅ Port mapping enables access from host network"
echo ""
echo "To cleanup:"
echo "  docker compose -f docker-compose-mysql.yml down -v"
echo ""
