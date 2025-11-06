# Opdracht 3a: Traefik Reverse Proxy

**Punten**: 2  
**Tutorial**: [Traefik Quick Start](https://doc.traefik.io/traefik/getting-started/quick-start/)

---

## 📝 Opdracht

Maak kennis met Traefik - een product dat load balancing en reverse proxy verzorgt. Maak screenshots van de uitkomsten en leg uit wat een Reverse proxy doet.

---

## 🎯 Wat is een Reverse Proxy?

### Forward Proxy vs Reverse Proxy

```
FORWARD PROXY (Client-side)
┌────────┐        ┌───────┐        ┌────────┐
│ Client │───────▶│ Proxy │───────▶│Internet│
└────────┘        └───────┘        └────────┘
    Hides client identity

REVERSE PROXY (Server-side)
┌────────┐        ┌───────────┐    ┌────────┐
│ Client │───────▶│  Reverse  │───▶│ Server │
└────────┘        │   Proxy   │    ├────────┤
                  └───────────┘    │ Server │
                                   ├────────┤
                                   │ Server │
                                   └────────┘
    Distributes requests, hides backend
```

### Wat Doet een Reverse Proxy?

1. **Load Balancing** - Verdeelt traffic over meerdere servers
2. **SSL Termination** - Handelt HTTPS af, backend kan HTTP gebruiken
3. **Caching** - Cached responses voor betere performance
4. **Compression** - Comprimeert responses
5. **Security** - Verbergt backend architectuur
6. **Routing** - Routes requests naar juiste backend service

---

## 🚀 Deployment

### Vereisten

Zorg dat Docker Swarm actief is:
```bash
# Check swarm status
pct exec 150 -- docker info | grep "Swarm: active"

# Als niet actief, run lesson9 setup eerst
cd /root/lesson9
./setup-swarm.sh
```

### Stap 1: Deploy Traefik Stack

```bash
# Kopieer bestanden
pct push 150 traefik.yml /root/opdracht3/traefik/traefik.yml
pct push 150 docker-compose.yml /root/opdracht3/traefik/docker-compose.yml

# Deploy als stack
pct exec 150 -- docker stack deploy -c /root/opdracht3/traefik/docker-compose.yml traefik
```

### Stap 2: Verificatie

```bash
# Check services
pct exec 150 -- docker service ls

# Expected output:
# NAME                    REPLICAS   IMAGE
# traefik_traefik         1/1        traefik:v2.10
# traefik_whoami          3/3        traefik/whoami:latest
# traefik_nginx-app       3/3        nginx:alpine
# traefik_visualizer      1/1        dockersamples/visualizer

# Check logs
pct exec 150 -- docker service logs traefik_traefik
```

---

## 🧪 Testing

### 1. Access Traefik Dashboard

```bash
# Via browser: http://10.24.27.150:8080
# Of via curl:
curl http://10.24.27.150:8080/api/overview
```

Dashboard shows:
- Active routers
- Services and load balancers
- Backends and their health
- Real-time metrics

### 2. Test Load Balancing

```bash
# Whoami service - shows which container responded
for i in {1..10}; do
  curl http://10.24.27.150/whoami
  echo "---"
done

# You'll see different container IDs - that's load balancing!
```

Expected output (rotating):
```
Hostname: whoami.1.abc123
IP: 10.0.1.10
---
Hostname: whoami.2.def456
IP: 10.0.1.11
---
Hostname: whoami.3.ghi789
IP: 10.0.1.12
---
```

### 3. Test Nginx Service

```bash
# Access nginx service
curl http://10.24.27.150/app

# Multiple requests show load balancing
for i in {1..5}; do
  curl -s http://10.24.27.150/app | grep -i server
done
```

### 4. Test with Host Headers

```bash
# Access via Host header
curl -H "Host: whoami.local" http://10.24.27.150/
curl -H "Host: nginx.local" http://10.24.27.150/
```

---

## 📸 Screenshots voor Beoordeling

Maak screenshots van:
1. ✅ Traefik Dashboard (http://10.24.27.150:8080)
2. ✅ Service list showing all routers
3. ✅ `curl` output showing different container IDs (load balancing)
4. ✅ Docker service ls output
5. ✅ Visualizer showing swarm services (http://10.24.27.150:9090)

---

## 🎯 Hoe Werkt Traefik?

### Architecture

```
                    Traefik
┌─────────────────────────────────────────┐
│                                         │
│  ┌──────────┐       ┌──────────┐       │
│  │ Router   │──────▶│Middleware│       │
│  │(Routing  │       │(Auth,    │       │
│  │ Rules)   │       │ Headers) │       │
│  └──────────┘       └──────────┘       │
│       │                    │            │
│       ▼                    ▼            │
│  ┌─────────────────────────────┐       │
│  │    Load Balancer            │       │
│  └─────────────────────────────┘       │
│       │         │         │             │
└───────┼─────────┼─────────┼─────────────┘
        │         │         │
        ▼         ▼         ▼
   ┌────────┐┌────────┐┌────────┐
   │Backend1││Backend2││Backend3│
   └────────┘└────────┘└────────┘
```

### Key Concepts

#### 1. Entry Points
```yaml
entryPoints:
  web:
    address: ":80"      # HTTP traffic
  websecure:
    address: ":443"     # HTTPS traffic
```

#### 2. Routers
```yaml
# Labels in docker-compose
labels:
  - "traefik.http.routers.myapp.rule=Host(`app.local`)"
  - "traefik.http.routers.myapp.entrypoints=web"
```

#### 3. Services
```yaml
labels:
  - "traefik.http.services.myapp.loadbalancer.server.port=80"
```

#### 4. Middlewares
```yaml
labels:
  - "traefik.http.middlewares.myauth.basicauth.users=user:$$apr1$$..."
  - "traefik.http.routers.myapp.middlewares=myauth"
```

---

## 🔧 Traefik Features Demo

### Feature 1: Automatic Service Discovery

Traefik automatically discovers services via Docker labels:
```yaml
labels:
  - "traefik.enable=true"  # Enable for this service
```

### Feature 2: Load Balancing Algorithms

```yaml
# Round Robin (default)
labels:
  - "traefik.http.services.myapp.loadbalancer.server.port=80"

# Weighted Round Robin
labels:
  - "traefik.http.services.myapp.loadbalancer.server.weight=10"

# Sticky Sessions
labels:
  - "traefik.http.services.myapp.loadbalancer.sticky.cookie=true"
```

### Feature 3: Health Checks

```yaml
labels:
  - "traefik.http.services.myapp.loadbalancer.healthcheck.path=/health"
  - "traefik.http.services.myapp.loadbalancer.healthcheck.interval=10s"
```

### Feature 4: Path-based Routing

```yaml
# Route based on path
labels:
  - "traefik.http.routers.api.rule=PathPrefix(`/api`)"
  - "traefik.http.routers.web.rule=PathPrefix(`/web`)"
```

---

## 🎮 Advanced Usage

### Add New Service to Traefik

```bash
# Create new service
pct exec 150 -- docker service create \
  --name myapp \
  --network traefik_public \
  --label "traefik.enable=true" \
  --label "traefik.http.routers.myapp.rule=Host(\`myapp.local\`)" \
  --label "traefik.http.services.myapp.loadbalancer.server.port=80" \
  --replicas 3 \
  nginx:alpine

# Test it
curl -H "Host: myapp.local" http://10.24.27.150/
```

### Scale Services

```bash
# Scale up
pct exec 150 -- docker service scale traefik_whoami=5

# Watch Traefik dashboard - new backends appear automatically!

# Scale down
pct exec 150 -- docker service scale traefik_whoami=2
```

### Update Service

```bash
# Rolling update
pct exec 150 -- docker service update --image nginx:latest traefik_nginx-app

# Traefik handles this gracefully with zero downtime!
```

---

## 📊 Monitoring

### View Metrics

```bash
# Prometheus metrics endpoint
curl http://10.24.27.150:8080/metrics
```

### View Access Logs

```bash
# Service logs
pct exec 150 -- docker service logs -f traefik_traefik
```

---

## 🐛 Troubleshooting

### Service niet bereikbaar

**Check 1**: Is service in traefik_public network?
```bash
pct exec 150 -- docker service inspect traefik_whoami --format='{{json .Spec.TaskTemplate.Networks}}'
```

**Check 2**: Zijn labels correct?
```bash
pct exec 150 -- docker service inspect traefik_whoami --format='{{json .Spec.Labels}}'
```

**Check 3**: Check Traefik logs
```bash
pct exec 150 -- docker service logs traefik_traefik | grep ERROR
```

### Dashboard niet beschikbaar

```bash
# Check if Traefik is running
pct exec 150 -- docker service ps traefik_traefik

# Check port binding
pct exec 150 -- netstat -tulpn | grep 8080
```

---

## 🆚 Traefik vs Nginx

| Feature | Traefik | Nginx |
|---------|---------|-------|
| **Auto Discovery** | ✅ Yes (Docker, Swarm, K8s) | ❌ No (manual config) |
| **Dynamic Config** | ✅ Yes | ❌ No (reload needed) |
| **Dashboard** | ✅ Built-in | ❌ Separate (Nginx Plus) |
| **Let's Encrypt** | ✅ Automatic | ⚠️ Manual (certbot) |
| **Learning Curve** | Easy | Moderate |
| **Performance** | Good | Excellent |
| **Use Case** | Modern, container-based | Traditional, high-performance |

---

## 📚 Referenties

- [Traefik Documentation](https://doc.traefik.io/traefik/)
- [Traefik Quick Start](https://doc.traefik.io/traefik/getting-started/quick-start/)
- [Docker Provider](https://doc.traefik.io/traefik/providers/docker/)
- [Traefik with Docker Swarm](https://doc.traefik.io/traefik/providers/docker/#docker-swarm-mode)
