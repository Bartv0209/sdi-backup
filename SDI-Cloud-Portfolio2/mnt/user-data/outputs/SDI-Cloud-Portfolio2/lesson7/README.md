# Lesson 7: Build Image with Dockerfile

**Punten**: 3  
**Tutorial**: [Simplilearn Docker Tutorial - Lesson 7](https://www.simplilearn.com/tutorials/docker-tutorial)

---

## 📝 Opdracht

Build een custom Docker image met een Dockerfile en create een nieuwe Container op elk Docker instance op het Proxmox cluster.

---

## 📦 Wat Zit in Deze Lesson

### 1. Dockerfile
Een multi-stage Python Flask applicatie die:
- ✅ Python 3.11 slim base image gebruikt
- ✅ System dependencies installeert
- ✅ Python packages installeert via requirements.txt
- ✅ Non-root user aanmaakt voor security
- ✅ Health check implementeert
- ✅ Poort 8080 exposed

### 2. Flask Application (`app.py`)
Een eenvoudige web API met endpoints:
- `/` - Home page met container info
- `/health` - Health check endpoint
- `/info` - System information

### 3. Requirements (`requirements.txt`)
- Flask 3.0.0
- Werkzeug 3.0.1

---

## 🚀 Deployment op Alle Nodes

### Stap 1: Kopieer Bestanden naar Containers

```bash
# Maak working directory op alle containers
for node_ip in 10.24.27.2 10.24.27.3 10.24.27.4; do
  if [ "$node_ip" == "10.24.27.2" ]; then
    # Lokaal (pve1)
    pct exec 150 -- mkdir -p /root/lesson7
    pct push 150 Dockerfile /root/lesson7/Dockerfile
    pct push 150 app.py /root/lesson7/app.py
    pct push 150 requirements.txt /root/lesson7/requirements.txt
  else
    # Remote (pve2 & pve3)
    ssh root@$node_ip "pct exec 150 -- mkdir -p /root/lesson7"
    scp Dockerfile root@$node_ip:/tmp/
    scp app.py root@$node_ip:/tmp/
    scp requirements.txt root@$node_ip:/tmp/
    ssh root@$node_ip "pct push 150 /tmp/Dockerfile /root/lesson7/Dockerfile"
    ssh root@$node_ip "pct push 150 /tmp/app.py /root/lesson7/app.py"
    ssh root@$node_ip "pct push 150 /tmp/requirements.txt /root/lesson7/requirements.txt"
  fi
  echo "✅ Files copied to node $node_ip"
done
```

### Stap 2: Build Image op Alle Nodes

```bash
# Build op pve1 (lokaal)
echo "Building on pve1..."
pct exec 150 -- docker build -t sdi-cloud-demo:1.0 /root/lesson7/

# Build op pve2
echo "Building on pve2..."
ssh root@10.24.27.3 "pct exec 150 -- docker build -t sdi-cloud-demo:1.0 /root/lesson7/"

# Build op pve3
echo "Building on pve3..."
ssh root@10.24.27.4 "pct exec 150 -- docker build -t sdi-cloud-demo:1.0 /root/lesson7/"
```

### Stap 3: Run Containers

```bash
# Run op pve1
pct exec 150 -- docker run -d --name demo-app -p 8080:8080 sdi-cloud-demo:1.0

# Run op pve2
ssh root@10.24.27.3 "pct exec 150 -- docker run -d --name demo-app -p 8080:8080 sdi-cloud-demo:1.0"

# Run op pve3
ssh root@10.24.27.4 "pct exec 150 -- docker run -d --name demo-app -p 8080:8080 sdi-cloud-demo:1.0"
```

---

## 🧪 Verificatie

### Check Images
```bash
# Op alle nodes
pct exec 150 -- docker images | grep sdi-cloud-demo
ssh root@10.24.27.3 "pct exec 150 -- docker images | grep sdi-cloud-demo"
ssh root@10.24.27.4 "pct exec 150 -- docker images | grep sdi-cloud-demo"
```

### Check Running Containers
```bash
# Op alle nodes
pct exec 150 -- docker ps | grep demo-app
ssh root@10.24.27.3 "pct exec 150 -- docker ps | grep demo-app"
ssh root@10.24.27.4 "pct exec 150 -- docker ps | grep demo-app"
```

### Test Application
```bash
# Test from Proxmox host
curl http://10.24.27.150:8080/
curl http://10.24.27.151:8080/
curl http://10.24.27.152:8080/

# Test health endpoint
curl http://10.24.27.150:8080/health
```

Expected output:
```json
{
  "message": "SDI-Cloud Portfolio 2 - Docker Demo",
  "container_id": "abc123def456",
  "timestamp": "2025-10-30T14:30:00.123456",
  "version": "1.0"
}
```

---

## 📸 Screenshots voor Beoordeling

Maak screenshots van:
1. ✅ `docker build` output op alle 3 nodes
2. ✅ `docker images` lijst met jouw custom image
3. ✅ `docker ps` met running containers
4. ✅ `curl` output van de applicatie

---

## 🔧 Dockerfile Best Practices

### Wat is Goed in Deze Dockerfile

```dockerfile
# 1. Specifieke versie (niet 'latest')
FROM python:3.11-slim

# 2. Single layer voor apt-get
RUN apt-get update && \
    apt-get install -y --no-install-recommends curl && \
    rm -rf /var/lib/apt/lists/*

# 3. Copy requirements eerst (caching)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# 4. Non-root user voor security
USER appuser

# 5. Health check
HEALTHCHECK --interval=30s CMD curl -f http://localhost:8080/health
```

---

## 🐛 Troubleshooting

### Build fails met network error
```bash
# Check internet in container
pct exec 150 -- ping -c3 1.1.1.1

# Check DNS
pct exec 150 -- cat /etc/resolv.conf
```

### Container exits immediately
```bash
# Check logs
pct exec 150 -- docker logs demo-app

# Run interactively for debugging
pct exec 150 -- docker run -it --rm sdi-cloud-demo:1.0 /bin/bash
```

### Port already in use
```bash
# Check what's using the port
pct exec 150 -- netstat -tulpn | grep 8080

# Stop old container
pct exec 150 -- docker stop demo-app
pct exec 150 -- docker rm demo-app
```

---

## 🎯 Alternatieve Opdrachten

Als je een andere applicatie wilt gebruiken:

### Nginx Static Site
```dockerfile
FROM nginx:alpine
COPY index.html /usr/share/nginx/html/
EXPOSE 80
```

### Node.js App
```dockerfile
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
EXPOSE 3000
CMD ["node", "server.js"]
```

---

## 📚 Referenties

- [Dockerfile Best Practices](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)
- [Docker Build Reference](https://docs.docker.com/engine/reference/builder/)
- [Flask Documentation](https://flask.palletsprojects.com/)
