# Opdracht 3b: Nginx Load Balancer

**Punten**: 6  
**Opdracht**: Kies een tutorial waarin men in Docker een load balancer/proxy toepast met behulp van Nginx. Volg de tutorial en leg per stap je handeling vast.

---

## 📝 Opdracht

Implementeer een Nginx-based load balancer in Docker Swarm die:
- ✅ Traffic distribueert over meerdere backend servers
- ✅ Health checks uitvoert
- ✅ Verschillende load balancing algoritmes demonstreert
- ✅ Logging en monitoring heeft

---

## 🎯 Wat is Load Balancing?

### Load Balancer Architectuur

```
                    ┌─────────────┐
                    │   Clients   │
                    └──────┬──────┘
                           │
                           │  All requests
                           │
                    ┌──────▼──────┐
                    │    Nginx    │
                    │Load Balancer│
                    └──────┬──────┘
                           │
        ┌──────────────────┼──────────────────┐
        │                  │                  │
   ┌────▼────┐        ┌────▼────┐       ┌────▼────┐
   │  Web1   │        │  Web2   │       │  Web3   │
   │ (2 inst)│        │ (2 inst)│       │ (2 inst)│
   └─────────┘        └─────────┘       └─────────┘
   Weight: 3          Weight: 2         Weight: 1
```

### Load Balancing Algorithms

1. **Round Robin** - Requests verdeeld in volgorde
2. **Least Connections** - Naar server met minste actieve connecties
3. **IP Hash** - Zelfde client → zelfde server (sticky sessions)
4. **Weighted** - Servers met hogere weight krijgen meer traffic

---

## 🚀 Deployment

### Vereisten

```bash
# Check swarm status
pct exec 150 -- docker info | grep "Swarm: active"

# Als niet actief, run lesson9 setup eerst
cd /root/lesson9
./setup-swarm.sh
```

### Stap 1: Prepareer Configuratie

```bash
# Maak directories
pct exec 150 -- mkdir -p /root/opdracht3/nginx/html/{web1,web2,web3}

# Kopieer bestanden
pct push 150 nginx.conf /root/opdracht3/nginx/nginx.conf
pct push 150 docker-compose.yml /root/opdracht3/nginx/docker-compose.yml
```

### Stap 2: Deploy Stack

```bash
# Deploy
pct exec 150 -- docker stack deploy -c /root/opdracht3/nginx/docker-compose.yml nginx-lb

# Check services
pct exec 150 -- docker service ls | grep nginx-lb

# Expected:
# nginx-lb_nginx-lb          1/1        nginx:alpine
# nginx-lb_web1              2/2        nginx:alpine
# nginx-lb_web2              2/2        nginx:alpine
# nginx-lb_web3              2/2        nginx:alpine
```

### Stap 3: Verify Deployment

```bash
# Check all tasks
pct exec 150 -- docker stack ps nginx-lb

# Check logs
pct exec 150 -- docker service logs nginx-lb_nginx-lb
```

---

## 🧪 Testing Load Balancing

### Test 1: Basic Round Robin

```bash
# Send 20 requests and see distribution
for i in {1..20}; do
  curl -s http://10.24.27.150:8888/ | head -1
done | sort | uniq -c

# Expected output (with weight 3:2:1):
#   10 Server: web1 - Container: xyz123
#    6 Server: web2 - Container: abc456
#    4 Server: web3 - Container: def789
```

### Test 2: Load Distribution Analysis

```bash
# More detailed test
echo "Testing load distribution..."
for i in {1..100}; do
  curl -s http://10.24.27.150:8888/
done | grep "Server:" | sort | uniq -c | sort -rn

# Should see ~50% web1, ~33% web2, ~17% web3
```

### Test 3: Concurrent Requests

```bash
# Test with concurrent connections
ab -n 1000 -c 10 http://10.24.27.150:8888/

# Or with siege
siege -c 10 -r 100 http://10.24.27.150:8888/
```

### Test 4: Health Check

```bash
# Test nginx health endpoint
curl http://10.24.27.150:8888/nginx-health

# Expected: "healthy"
```

---

## 📸 Screenshots voor Beoordeling

Maak screenshots en/of screen recording van:
1. ✅ `docker stack deploy` output
2. ✅ `docker service ls` showing all services
3. ✅ Load distribution test results
4. ✅ `curl` output showing different backend servers
5. ✅ Nginx access logs
6. ✅ Load test results (ab/siege)
7. ✅ Service scaling demonstration

---

## 🎮 Demonstratie Scenarios

### Scenario 1: Scale Backend Servers

```bash
# Current state
pct exec 150 -- docker service ls | grep nginx-lb

# Scale web1 to 4 replicas
pct exec 150 -- docker service scale nginx-lb_web1=4

# Watch nginx automatically distribute to new instances
for i in {1..20}; do
  curl -s http://10.24.27.150:8888/ | grep web1
done
```

### Scenario 2: Simulate Server Failure

```bash
# Get tasks for web2
pct exec 150 -- docker service ps nginx-lb_web2

# Stop a container (simulate failure)
pct exec 150 -- docker stop $(pct exec 150 -- docker ps -q --filter label=instance=web2 | head -1)

# Nginx automatically routes around failed server
# Test continues to work:
curl http://10.24.27.150:8888/
```

### Scenario 3: Zero-Downtime Updates

```bash
# Update backend image
pct exec 150 -- docker service update \
  --image nginx:latest \
  --update-parallelism 1 \
  --update-delay 10s \
  nginx-lb_web1

# Traffic continues during update!
while true; do curl -s http://10.24.27.150:8888/ | head -1; sleep 1; done
```

### Scenario 4: Different Load Balancing Methods

**Round Robin (huidige configuratie)**
```nginx
upstream backend_servers {
    server web1:80;
    server web2:80;
    server web3:80;
}
```

**Least Connections**
```nginx
upstream backend_servers {
    least_conn;
    server web1:80;
    server web2:80;
    server web3:80;
}
```

**IP Hash (Sticky Sessions)**
```nginx
upstream backend_servers {
    ip_hash;
    server web1:80;
    server web2:80;
    server web3:80;
}
```

**Weighted Round Robin (huidige config)**
```nginx
upstream backend_servers {
    server web1:80 weight=3;  # Gets 50% of traffic
    server web2:80 weight=2;  # Gets 33% of traffic
    server web3:80 weight=1;  # Gets 17% of traffic
}
```

---

## 📊 Monitoring & Logging

### View Access Logs

```bash
# Real-time access log
pct exec 150 -- docker service logs -f nginx-lb_nginx-lb

# Example log entry:
# 10.0.1.2 - - [30/Oct/2025:14:30:00 +0000] "GET / HTTP/1.1" 200 45
```

### Analyze Log Statistics

```bash
# Get log file from container
pct exec 150 -- docker exec $(pct exec 150 -- docker ps -q --filter label=app=nginx-loadbalancer | head -1) cat /var/log/nginx/loadbalancer_access.log > /tmp/access.log

# Count requests per backend
grep "proxy_pass" /tmp/access.log | sort | uniq -c

# Response time analysis
awk '{print $NF}' /tmp/access.log | sort -n | tail -10
```

### Load Testing with Apache Bench

```bash
# Install ab if not present
pct exec 150 -- apk add apache2-utils

# Run load test
pct exec 150 -- ab -n 10000 -c 100 http://nginx-lb:80/

# Key metrics:
# - Requests per second
# - Time per request
# - Transfer rate
# - Connection times
```

---

## 🔧 Nginx Configuration Explained

### Upstream Block

```nginx
upstream backend_servers {
    # Sticky sessions based on IP
    ip_hash;
    
    # Server definitions
    server web1:80 weight=3 max_fails=3 fail_timeout=30s;
    #      │        │        │          │
    #      │        │        │          └─ Time to wait before retry
    #      │        │        └─ Max failed health checks
    #      │        └─ Traffic weight (relative)
    #      └─ Backend server address
    
    # Connection pooling
    keepalive 32;  # Keep 32 connections open to backends
}
```

### Server Block

```nginx
server {
    listen 80;
    server_name loadbalancer.local;
    
    location / {
        # Pass to upstream
        proxy_pass http://backend_servers;
        
        # Important headers
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        
        # Timeouts
        proxy_connect_timeout 60s;
        proxy_read_timeout 60s;
        
        # HTTP/1.1 for keepalive
        proxy_http_version 1.1;
        proxy_set_header Connection "";
    }
}
```

---

## 🎯 Advanced Features

### Feature 1: Session Persistence (Sticky Sessions)

```nginx
# Method 1: IP Hash
upstream backend {
    ip_hash;
    server web1:80;
    server web2:80;
}

# Method 2: Cookie-based (Nginx Plus)
upstream backend {
    server web1:80;
    server web2:80;
    sticky cookie srv_id expires=1h domain=.example.com path=/;
}
```

### Feature 2: Health Checks

```nginx
# Passive health checks (open source)
upstream backend {
    server web1:80 max_fails=3 fail_timeout=30s;
    server web2:80 max_fails=3 fail_timeout=30s;
}

# Active health checks (Nginx Plus only)
upstream backend {
    zone backend 64k;
    server web1:80;
    server web2:80;
}

server {
    location / {
        proxy_pass http://backend;
        health_check interval=5s fails=3 passes=2;
    }
}
```

### Feature 3: Rate Limiting

```nginx
# Define rate limit zone
limit_req_zone $binary_remote_addr zone=mylimit:10m rate=10r/s;

server {
    location / {
        # Apply rate limit
        limit_req zone=mylimit burst=20 nodelay;
        proxy_pass http://backend_servers;
    }
}
```

### Feature 4: Caching

```nginx
# Define cache
proxy_cache_path /var/cache/nginx levels=1:2 keys_zone=my_cache:10m max_size=1g inactive=60m;

server {
    location / {
        proxy_cache my_cache;
        proxy_cache_valid 200 60m;
        proxy_cache_use_stale error timeout http_500 http_502 http_503;
        
        proxy_pass http://backend_servers;
    }
}
```

---

## 🆚 Load Balancing Methods Comparison

| Method | Pro | Con | Use Case |
|--------|-----|-----|----------|
| **Round Robin** | Simple, fair | No session persistence | Stateless apps |
| **Least Conn** | Balances load well | More overhead | Long-lived connections |
| **IP Hash** | Session persistence | Uneven distribution | Session-based apps |
| **Weighted** | Control distribution | Manual tuning | Heterogeneous servers |

---

## 🐛 Troubleshooting

### Backend not reachable

```bash
# Check if backend is running
pct exec 150 -- docker service ps nginx-lb_web1

# Check network
pct exec 150 -- docker exec $(pct exec 150 -- docker ps -q --filter label=app=nginx-loadbalancer | head -1) ping -c 3 web1

# Check DNS resolution
pct exec 150 -- docker exec $(pct exec 150 -- docker ps -q --filter label=app=nginx-loadbalancer | head -1) nslookup web1
```

### 502 Bad Gateway errors

```bash
# Check backend logs
pct exec 150 -- docker service logs nginx-lb_web1

# Check nginx error log
pct exec 150 -- docker service logs nginx-lb_nginx-lb | grep error

# Test backend directly
pct exec 150 -- docker exec $(pct exec 150 -- docker ps -q --filter label=instance=web1 | head -1) curl localhost
```

### Uneven load distribution

```bash
# Check weights in config
pct exec 150 -- docker exec $(pct exec 150 -- docker ps -q --filter label=app=nginx-loadbalancer | head -1) cat /etc/nginx/conf.d/default.conf | grep weight

# Check number of replicas
pct exec 150 -- docker service ls | grep nginx-lb

# Scale if needed
pct exec 150 -- docker service scale nginx-lb_web2=4
```

---

## 📚 Tutorial Stappen Samenvatting

### Stap 1: Setup (5 min)
- ✅ Docker Swarm geïnitialiseerd
- ✅ Nginx config gemaakt
- ✅ Docker Compose file gemaakt

### Stap 2: Deployment (5 min)
- ✅ Stack deployed
- ✅ Services geverifieerd
- ✅ Logs gecheckt

### Stap 3: Testing (10 min)
- ✅ Basic connectivity getest
- ✅ Load distribution getest
- ✅ Health checks getest
- ✅ Load test uitgevoerd

### Stap 4: Advanced (10 min)
- ✅ Scaling gedemonstreerd
- ✅ Failure scenario getest
- ✅ Zero-downtime update getest
- ✅ Monitoring bekeken

### Stap 5: Documentation (10 min)
- ✅ Screenshots gemaakt
- ✅ Screen recording gemaakt
- ✅ Markdown documentatie geschreven

---

## 📚 Referenties

- [Nginx Load Balancing Guide](https://docs.nginx.com/nginx/admin-guide/load-balancer/http-load-balancer/)
- [Nginx Upstream Module](http://nginx.org/en/docs/http/ngx_http_upstream_module.html)
- [Docker Swarm Load Balancing](https://docs.docker.com/engine/swarm/ingress/)
- [Nginx + Docker Tutorial](https://www.nginx.com/blog/docker-swarm-load-balancing-nginx-plus/)
