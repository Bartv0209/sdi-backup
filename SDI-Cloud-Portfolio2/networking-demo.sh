#!/usr/bin/env bash
set -euo pipefail

# ====================================================================
# DOCKER NETWORKING DEMO SCRIPT
# Portfolio 2 - Lesson 10: Basic Docker Networking Commands
# ====================================================================

echo "==========================================="
echo "SDI-Cloud Portfolio 2 - Lesson 10"
echo "Docker Networking Commands Demo"
echo "==========================================="
echo ""

# Function to run command and show output
run_demo() {
  local description="$1"
  local command="$2"
  
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "📌 $description"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "Command: $command"
  echo ""
  
  eval "$command"
  
  echo ""
  read -p "Press Enter to continue..."
  echo ""
}

# 1. List all networks
run_demo "1. List all Docker networks" \
  "docker network ls"

# 2. Inspect bridge network
run_demo "2. Inspect default bridge network" \
  "docker network inspect bridge"

# 3. Create a custom bridge network
run_demo "3. Create custom bridge network 'sdi-net'" \
  "docker network create --driver bridge sdi-net"

# 4. List networks again (should show new network)
run_demo "4. Verify new network was created" \
  "docker network ls"

# 5. Inspect custom network
run_demo "5. Inspect custom network details" \
  "docker network inspect sdi-net"

# 6. Create container on default network
run_demo "6. Create container 'web1' on default network" \
  "docker run -d --name web1 nginx:alpine"

# 7. Create container on custom network
run_demo "7. Create container 'web2' on custom network" \
  "docker run -d --name web2 --network sdi-net nginx:alpine"

# 8. Inspect containers to see networks
run_demo "8. Check web1 network settings" \
  "docker inspect web1 --format='{{json .NetworkSettings.Networks}}' | python3 -m json.tool"

run_demo "9. Check web2 network settings" \
  "docker inspect web2 --format='{{json .NetworkSettings.Networks}}' | python3 -m json.tool"

# 10. Connect web1 to custom network
run_demo "10. Connect web1 to custom network" \
  "docker network connect sdi-net web1"

# 11. Verify web1 is on both networks
run_demo "11. Verify web1 is now on both networks" \
  "docker inspect web1 --format='{{json .NetworkSettings.Networks}}' | python3 -m json.tool"

# 12. Test connectivity between containers
run_demo "12. Test connectivity: web1 can ping web2" \
  "docker exec web1 ping -c 3 web2"

# 13. Disconnect from network
run_demo "13. Disconnect web1 from custom network" \
  "docker network disconnect sdi-net web1"

# 14. Try ping again (should fail)
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📌 14. Try to ping after disconnect (should timeout)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Command: docker exec web1 ping -c 3 -W 1 web2"
echo ""
docker exec web1 ping -c 3 -W 1 web2 || echo "✓ Ping failed as expected (containers are isolated)"
echo ""
read -p "Press Enter to continue..."
echo ""

# 15. Create overlay network (requires swarm)
if docker info | grep -q "Swarm: active"; then
  run_demo "15. Create overlay network (Swarm is active)" \
    "docker network create --driver overlay --attachable sdi-overlay"
else
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "📌 15. Overlay network (skipped - requires Swarm)"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "⚠️  Swarm is not active. Run setup-swarm.sh from lesson9 first."
  echo ""
  read -p "Press Enter to continue..."
  echo ""
fi

# 16. Show all networks
run_demo "16. Final network list" \
  "docker network ls"

# 17. Network usage by containers
run_demo "17. Show containers and their networks" \
  "docker ps --format 'table {{.Names}}\t{{.Networks}}'"

# Cleanup section
echo "==========================================="
echo "🧹 Cleanup"
echo "==========================================="
echo ""
echo "Would you like to clean up the demo resources?"
echo "This will remove:"
echo "  - Containers: web1, web2"
echo "  - Networks: sdi-net, sdi-overlay (if created)"
echo ""
read -p "Clean up? (y/N): " -n 1 -r
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
  echo "Cleaning up..."
  
  # Stop and remove containers
  docker stop web1 web2 2>/dev/null || true
  docker rm web1 web2 2>/dev/null || true
  echo "✓ Containers removed"
  
  # Remove networks
  docker network rm sdi-net 2>/dev/null || true
  docker network rm sdi-overlay 2>/dev/null || true
  echo "✓ Networks removed"
  
  echo "✓ Cleanup complete!"
else
  echo "Cleanup skipped. To clean up manually later:"
  echo "  docker stop web1 web2"
  echo "  docker rm web1 web2"
  echo "  docker network rm sdi-net sdi-overlay"
fi

echo ""
echo "==========================================="
echo "✅ Demo Complete!"
echo "==========================================="
echo ""
echo "Key Takeaways:"
echo "  1. Docker has multiple network drivers (bridge, host, overlay, macvlan)"
echo "  2. Default bridge network provides basic connectivity"
echo "  3. Custom networks enable DNS-based container discovery"
echo "  4. Containers on same network can communicate by name"
echo "  5. Overlay networks work across swarm nodes"
echo ""
echo "For more info, see: docker network --help"
echo ""
