# Lesson 9: Docker Swarm

**Punten**: 3 + 1 bonus  
**Tutorial**: [Simplilearn Docker Tutorial - Lesson 9](https://www.simplilearn.com/tutorials/docker-tutorial)

---

## 📝 Opdracht

Voer geautomatiseerd de stappen uit op alle Docker omgevingen op het Proxmox cluster. Met als resultaat 3 swarms met 3 managers (op elke Proxmox node 1).

**Extra (1pt)**: Alle swarms via een centrale manager.

---

## 🎯 Wat is Docker Swarm?

Docker Swarm is een container orchestration tool die:
- ✅ Meerdere Docker hosts clustert
- ✅ Load balancing verzorgt
- ✅ High availability biedt
- ✅ Auto-scaling mogelijk maakt
- ✅ Rolling updates ondersteunt

### Swarm Architectuur

```
┌─────────────────────────────────────────────────┐
│              Docker Swarm Cluster               │
├─────────────────────────────────────────────────┤
│  Manager Node (pve1)    - Leader               │
│    └─ 10.24.27.150                             │
│                                                 │
│  Manager Node (pve2)    - Reachable            │
│    └─ 10.24.27.151                             │
│                                                 │
│  Manager Node (pve3)    - Reachable            │
│    └─ 10.24.27.152                             │
└─────────────────────────────────────────────────┘
```

---

## 🚀 Setup

### Automatische Setup (Aanbevolen)

```bash
# Maak script executable
chmod +x setup-swarm.sh

# Run het script
./setup-swarm.sh
```

Het script doet:
1. ✅ Check Docker op alle nodes
2. ✅ Clean oude swarm configuraties
3. ✅ Setup SSH tussen containers
4. ✅ Initialize swarm op pve1
5. ✅ Join pve2 en pve3 als managers
6. ✅ Deploy demo service
7. ✅ Verify setup

### Verwachte Output

```
[INFO] ===========================================
[INFO] SDI-Cloud Portfolio 2 - Lesson 9
[INFO] Docker Swarm Setup (3 Managers)
[INFO] ===========================================

[INFO] ✓ Docker is running on pve1 (10.24.27.150)
[INFO] ✓ Docker is running on pve2 (10.24.27.151)
[INFO] ✓ Docker is running on pve3 (10.24.27.152)

[INFO] Swarm initialized on pve1
[INFO] ✓ pve2 joined as manager
[INFO] ✓ pve3 joined as manager

[INFO] Swarm Nodes:
ID                            HOSTNAME   STATUS    AVAILABILITY   MANAGER STATUS
abc123 *                      pve1       Ready     Active         Leader
def456                        pve2       Ready     Active         Reachable
ghi789                        pve3       Ready     Active         Reachable
```

---

## 🧪 Verificatie

### Check Swarm Nodes
```bash
# Op pve1 (lokaal)
pct exec 150 -- docker node ls

# Verwachte output:
# ID                            HOSTNAME   STATUS    AVAILABILITY   MANAGER STATUS
# abc123def456ghi789 *          pve1       Ready     Active         Leader
# jkl012mno345pqr678            pve2       Ready     Active         Reachable
# stu901vwx234yz567             pve3       Ready     Active         Reachable
```

### Check Swarm Info
```bash
# Detailed swarm info
pct exec 150 -- docker info | grep -A10 "Swarm:"

# Check on other nodes
ssh root@10.24.27.3 "pct exec 150 -- docker info | grep -A10 'Swarm:'"
ssh root@10.24.27.4 "pct exec 150 -- docker info | grep -A10 'Swarm:'"
```

### Check Services
```bash
# List all services
pct exec 150 -- docker service ls

# Check service details
pct exec 150 -- docker service ps web-demo

# View service logs
pct exec 150 -- docker service logs web-demo
```

---

## 🎯 Deploy Stack

### Deploy Custom Stack
```bash
# Copy stack file to container
pct push 150 stack-demo.yml /root/lesson9/stack-demo.yml

# Deploy stack
pct exec 150 -- docker stack deploy -c /root/lesson9/stack-demo.yml demo

# Check stacks
pct exec 150 -- docker stack ls

# Check services in stack
pct exec 150 -- docker stack services demo

# Check tasks in stack
pct exec 150 -- docker stack ps demo
```

### Access Services
```bash
# Nginx web demo
curl http://10.24.27.150:8090

# Visualizer (web UI)
# Open in browser: http://10.24.27.150:9090

# Custom app
curl http://10.24.27.150:8080
```

---

## 📸 Screenshots voor Beoordeling

Maak screenshots van:
1. ✅ `docker node ls` - Showing 3 managers
2. ✅ `docker service ls` - Showing running services
3. ✅ `docker service ps web-demo` - Showing replicas across nodes
4. ✅ `docker stack ps demo` - Showing stack deployment
5. ✅ Visualizer web interface (http://10.24.27.150:9090)
6. ✅ Running script output

---

## 🔧 Handmatige Setup (Alternatief)

Als je het stap-voor-stap wilt doen:

### 1. Initialize Swarm op pve1
```bash
pct exec 150 -- docker swarm init --advertise-addr 10.24.27.150
```

### 2. Get Manager Token
```bash
MANAGER_TOKEN=$(pct exec 150 -- docker swarm join-token manager -q)
echo $MANAGER_TOKEN
```

### 3. Join pve2 als Manager
```bash
# SSH naar pve2 node
ssh root@10.24.27.3

# In pve2 container
pct exec 150 -- docker swarm join \
  --token $MANAGER_TOKEN \
  10.24.27.150:2377
```

### 4. Join pve3 als Manager
```bash
# SSH naar pve3 node
ssh root@10.24.27.4

# In pve3 container
pct exec 150 -- docker swarm join \
  --token $MANAGER_TOKEN \
  10.24.27.150:2377
```

---

## 🎮 Swarm Commands

### Node Management
```bash
# List nodes
docker node ls

# Inspect node
docker node inspect pve1

# Update node availability
docker node update --availability drain pve2
docker node update --availability active pve2

# Promote worker to manager
docker node promote <node-id>

# Demote manager to worker
docker node demote <node-id>
```

### Service Management
```bash
# Create service
docker service create --name web --replicas 3 -p 80:80 nginx

# Scale service
docker service scale web=5

# Update service
docker service update --image nginx:latest web

# Remove service
docker service rm web

# View service logs
docker service logs -f web
```

### Stack Management
```bash
# Deploy stack
docker stack deploy -c stack.yml mystack

# List stacks
docker stack ls

# List services in stack
docker stack services mystack

# Remove stack
docker stack rm mystack
```

---

## 🏆 Extra Opdracht (1 punt)

**Alle swarms via een centrale manager**

Dit is eigenlijk wat we al hebben! Omdat alle 3 nodes managers zijn, kun je vanaf elk van de 3 nodes de hele swarm beheren:

```bash
# Manage vanaf pve1
pct exec 150 -- docker node ls

# Manage vanaf pve2 (via SSH)
ssh root@10.24.27.3 "pct exec 150 -- docker node ls"

# Manage vanaf pve3 (via SSH)
ssh root@10.24.27.4 "pct exec 150 -- docker node ls"
```

Voor **één centraal management punt**, kun je:

1. **Optie A**: Gebruik pve1 als primary manager
2. **Optie B**: Maak een 4e node specifiek voor management
3. **Optie C**: Gebruik Portainer (web UI):

```bash
# Deploy Portainer op swarm
pct exec 150 -- docker service create \
  --name portainer \
  --publish 9000:9000 \
  --publish 8000:8000 \
  --constraint 'node.role == manager' \
  --mount type=bind,src=/var/run/docker.sock,dst=/var/run/docker.sock \
  --mount type=volume,src=portainer_data,dst=/data \
  portainer/portainer-ce:latest

# Access via browser: http://10.24.27.150:9000
```

---

## 🐛 Troubleshooting

### Swarm init fails
```bash
# Check if already in swarm
pct exec 150 -- docker info | grep Swarm

# Leave swarm if needed
pct exec 150 -- docker swarm leave --force
```

### Can't join swarm
```bash
# Check firewall - Swarm needs:
# - 2377/tcp (cluster management)
# - 7946/tcp+udp (node communication)
# - 4789/udp (overlay network)

# Check connectivity
pct exec 150 -- ping -c3 10.24.27.151
pct exec 150 -- nc -zv 10.24.27.150 2377
```

### Service won't deploy
```bash
# Check service errors
pct exec 150 -- docker service ps --no-trunc web-demo

# Check node status
pct exec 150 -- docker node ls

# Check if image exists on all nodes
pct exec 150 -- docker images
ssh root@10.24.27.3 "pct exec 150 -- docker images"
```

### Split-brain scenario
```bash
# If you have multiple leaders, force reelection
pct exec 150 -- docker swarm leave --force
# Re-initialize swarm
```

---

## 📚 Referenties

- [Docker Swarm Documentation](https://docs.docker.com/engine/swarm/)
- [Swarm Mode Key Concepts](https://docs.docker.com/engine/swarm/key-concepts/)
- [Deploy Services to Swarm](https://docs.docker.com/engine/swarm/services/)
- [Swarm Mode CLI Reference](https://docs.docker.com/engine/reference/commandline/swarm/)
