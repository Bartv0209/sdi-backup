# Lesson 10: Docker Networking Commands

**Punten**: 3  
**Tutorial**: [Simplilearn Docker Tutorial - Lesson 10](https://www.simplilearn.com/tutorials/docker-tutorial)

---

## 📝 Opdracht

Zet de "Basic Docker Networking Commands" in een script en laat het script de commando's een voor een uitvoeren.

---

## 🌐 Docker Network Drivers

Docker ondersteunt verschillende network drivers:

| Driver | Beschrijving | Use Case |
|--------|--------------|----------|
| **bridge** | Default, private internal network | Single host containers |
| **host** | Container uses host network directly | High performance, no isolation |
| **overlay** | Multi-host network for swarm | Distributed applications |
| **macvlan** | Assign MAC address to container | Legacy apps needing L2 access |
| **none** | No networking | Completely isolated containers |

---

## 🚀 Gebruik

### Run het Demo Script

```bash
# Kopieer naar container
pct push 150 networking-demo.sh /root/lesson10/networking-demo.sh

# Maak executable
pct exec 150 -- chmod +x /root/lesson10/networking-demo.sh

# Run het script
pct exec 150 -- /root/lesson10/networking-demo.sh
```

Het script demonstreert:
1. ✅ List networks
2. ✅ Inspect network details
3. ✅ Create custom network
4. ✅ Run containers on different networks
5. ✅ Connect/disconnect containers
6. ✅ Test inter-container connectivity
7. ✅ Overlay networks (if swarm active)

---

## 📚 Network Commands Reference

### Basic Commands

```bash
# List all networks
docker network ls

# Create network
docker network create my-net
docker network create --driver bridge --subnet 172.20.0.0/16 my-custom-net

# Inspect network
docker network inspect bridge

# Remove network
docker network rm my-net

# Prune unused networks
docker network prune
```

### Container Network Operations

```bash
# Run container on specific network
docker run -d --name web --network my-net nginx

# Connect running container to network
docker network connect my-net my-container

# Disconnect container from network
docker network disconnect my-net my-container

# Inspect container network settings
docker inspect my-container --format='{{json .NetworkSettings}}'
```

### Advanced Options

```bash
# Create network with custom subnet and gateway
docker network create \
  --driver bridge \
  --subnet 172.25.0.0/16 \
  --gateway 172.25.0.1 \
  --ip-range 172.25.1.0/24 \
  my-advanced-net

# Create overlay network (requires swarm)
docker network create --driver overlay --attachable my-overlay

# Assign static IP to container
docker run -d --name web \
  --network my-net \
  --ip 172.25.1.100 \
  nginx
```

---

## 🧪 Handmatige Verificatie

### Test 1: Bridge Network
```bash
# Create network
docker network create test-net

# Run two containers
docker run -d --name app1 --network test-net nginx:alpine
docker run -d --name app2 --network test-net nginx:alpine

# Test connectivity (by container name - DNS!)
docker exec app1 ping -c 3 app2

# Should work! Custom networks have built-in DNS
```

### Test 2: Network Isolation
```bash
# Create two separate networks
docker network create net1
docker network create net2

# Run containers on different networks
docker run -d --name web1 --network net1 nginx:alpine
docker run -d --name web2 --network net2 nginx:alpine

# Try to ping (should fail - different networks)
docker exec web1 ping -c 3 web2
# ❌ ping: bad address 'web2'
```

### Test 3: Multi-Network Container
```bash
# Container can be on multiple networks
docker run -d --name multi-web --network net1 nginx:alpine
docker network connect net2 multi-web

# Now it can reach both networks
docker exec multi-web ping -c 3 web1  # ✅ Works (same network: net1)
docker exec multi-web ping -c 3 web2  # ✅ Works (connected to net2)
```

---

## 📸 Screenshots voor Beoordeling

Maak screenshots van:
1. ✅ Script execution met alle stappen
2. ✅ `docker network ls` output
3. ✅ `docker network inspect` van custom network
4. ✅ Successful ping between containers
5. ✅ Failed ping after disconnect
6. ✅ Container with multiple networks

---

## 🎯 Network Types Uitgelegd

### Bridge Network (Default)

```
┌─────────────────────────────────────────┐
│         Host Machine                    │
│                                         │
│  ┌─────────────────────────────────┐   │
│  │  docker0 (172.17.0.1)          │   │
│  │                                 │   │
│  │  ┌──────────┐    ┌──────────┐  │   │
│  │  │Container1│    │Container2│  │   │
│  │  │172.17.0.2│    │172.17.0.3│  │   │
│  │  └──────────┘    └──────────┘  │   │
│  └─────────────────────────────────┘   │
│              │                          │
│              │ NAT                      │
│              ▼                          │
│         Host Network                    │
└─────────────────────────────────────────┘
```

**Use Case**: Standaard voor single-host deployments

### Overlay Network (Swarm)

```
┌─────────────┐      ┌─────────────┐      ┌─────────────┐
│   Node 1    │      │   Node 2    │      │   Node 3    │
│             │      │             │      │             │
│ ┌─────────┐ │      │ ┌─────────┐ │      │ ┌─────────┐ │
│ │Container│ │◄────►│ │Container│ │◄────►│ │Container│ │
│ │   A     │ │      │ │   B     │ │      │ │   C     │ │
│ └─────────┘ │      │ └─────────┘ │      │ └─────────┘ │
│      │      │      │      │      │      │      │      │
│  Overlay Net│      │  Overlay Net│      │  Overlay Net│
└──────┼──────┘      └──────┼──────┘      └──────┼──────┘
       │                    │                    │
       └────────────────────┴────────────────────┘
              VXLAN Tunnel (Encrypted)
```

**Use Case**: Multi-host networking in Swarm

### Host Network

```
┌─────────────────────────────────────────┐
│         Host Machine (10.24.27.150)    │
│                                         │
│         ┌──────────────────┐            │
│         │    Container     │            │
│         │  (no isolation)  │            │
│         │  Uses host IPs   │            │
│         └──────────────────┘            │
│                  │                      │
│            Direct Access                │
│                  ▼                      │
│         Host Network Stack              │
└─────────────────────────────────────────┘
```

**Use Case**: Maximum performance, no port mapping needed

---

## 🔧 Common Networking Patterns

### Pattern 1: Frontend + Backend
```bash
# Create network
docker network create app-tier

# Backend (database)
docker run -d \
  --name db \
  --network app-tier \
  -e MYSQL_ROOT_PASSWORD=secret \
  mysql:8.0

# Frontend (webapp)
docker run -d \
  --name web \
  --network app-tier \
  -p 8080:8080 \
  -e DB_HOST=db \
  my-webapp
```

### Pattern 2: Reverse Proxy
```bash
# Create network
docker network create web-tier

# Application containers
docker run -d --name app1 --network web-tier my-app
docker run -d --name app2 --network web-tier my-app

# Nginx reverse proxy
docker run -d \
  --name proxy \
  --network web-tier \
  -p 80:80 \
  -v ./nginx.conf:/etc/nginx/nginx.conf \
  nginx
```

### Pattern 3: Microservices
```bash
# Overlay network for swarm
docker network create --driver overlay microservices

# Deploy services
docker service create --name api --network microservices api:latest
docker service create --name worker --network microservices worker:latest
docker service create --name db --network microservices postgres:13
```

---

## 🐛 Troubleshooting

### Container can't resolve other containers
```bash
# Check if on same network
docker inspect container1 --format='{{json .NetworkSettings.Networks}}'

# Default bridge doesn't have DNS - use custom network
docker network create my-net
docker network connect my-net container1
docker network connect my-net container2
```

### Port binding conflicts
```bash
# Check what's using the port
netstat -tulpn | grep :8080

# Use different port
docker run -p 8081:80 nginx  # Host:Container
```

### Network not found
```bash
# List all networks
docker network ls

# Recreate if needed
docker network create my-net
```

### Can't remove network (in use)
```bash
# Find containers using network
docker network inspect my-net | grep Name

# Disconnect all containers
docker network disconnect -f my-net container1

# Then remove
docker network rm my-net
```

---

## 📚 Referenties

- [Docker Networking Overview](https://docs.docker.com/network/)
- [Bridge Network Tutorial](https://docs.docker.com/network/bridge/)
- [Overlay Networks](https://docs.docker.com/network/overlay/)
- [Network Commands Reference](https://docs.docker.com/engine/reference/commandline/network/)
