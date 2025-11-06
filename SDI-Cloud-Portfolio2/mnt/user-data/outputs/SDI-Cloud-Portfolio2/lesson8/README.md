# Lesson 8: Docker Compose

**Punten**: 3  
**Tutorial**: [Simplilearn Docker Tutorial - Lesson 8](https://www.simplilearn.com/tutorials/docker-tutorial)

---

## 📝 Opdracht

Installeer Docker Compose op alle 3 Docker installaties op het Proxmox cluster.

---

## 📦 Wat Zit in Deze Lesson

### 1. Docker Compose File
Een complete stack met:
- **MySQL 8.0** - Database server
- **phpMyAdmin** - Web interface voor MySQL
- **WebApp** - Jouw custom app uit Lesson 7

### 2. Features
- ✅ Service dependencies (webapp wacht op MySQL)
- ✅ Health checks
- ✅ Named volumes voor data persistentie
- ✅ Custom network
- ✅ Environment variables
- ✅ Restart policies

---

## 🚀 Installatie Docker Compose

Docker Compose is al geïnstalleerd via `mkdk.sh` in Lesson 4, maar hier is hoe je het handmatig kunt doen:

```bash
# Check huidige versie
pct exec 150 -- docker compose version

# Of oudere syntax
pct exec 150 -- docker-compose --version
```

Als het niet geïnstalleerd is:

```bash
# Installeer via apt (makkelijkst)
pct exec 150 -- apt-get update
pct exec 150 -- apt-get install -y docker-compose-v2

# Of download latest binary
pct exec 150 -- bash -c '
  COMPOSE_VERSION=$(curl -s https://api.github.com/repos/docker/compose/releases/latest | grep "tag_name" | cut -d"\"" -f4)
  curl -L "https://github.com/docker/compose/releases/download/${COMPOSE_VERSION}/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
  chmod +x /usr/local/bin/docker-compose
'
```

---

## 🚀 Deployment op Alle Nodes

### Stap 1: Kopieer Compose Files

```bash
# Kopieer naar alle nodes
for node_ip in 10.24.27.2 10.24.27.3 10.24.27.4; do
  if [ "$node_ip" == "10.24.27.2" ]; then
    # Lokaal (pve1)
    pct exec 150 -- mkdir -p /root/lesson8
    pct push 150 docker-compose.yml /root/lesson8/docker-compose.yml
    pct push 150 init.sql /root/lesson8/init.sql
  else
    # Remote (pve2 & pve3)
    ssh root@$node_ip "pct exec 150 -- mkdir -p /root/lesson8"
    scp docker-compose.yml root@$node_ip:/tmp/
    scp init.sql root@$node_ip:/tmp/
    ssh root@$node_ip "pct push 150 /tmp/docker-compose.yml /root/lesson8/"
    ssh root@$node_ip "pct push 150 /tmp/init.sql /root/lesson8/"
  fi
  echo "✅ Files copied to node $node_ip"
done
```

### Stap 2: Start Services op Alle Nodes

```bash
# Pve1 (lokaal)
echo "Starting services on pve1..."
pct exec 150 -- bash -c 'cd /root/lesson8 && docker compose up -d'

# Pve2
echo "Starting services on pve2..."
ssh root@10.24.27.3 "pct exec 150 -- bash -c 'cd /root/lesson8 && docker compose up -d'"

# Pve3
echo "Starting services on pve3..."
ssh root@10.24.27.4 "pct exec 150 -- bash -c 'cd /root/lesson8 && docker compose up -d'"
```

---

## 🧪 Verificatie

### Check Services
```bash
# Op pve1
pct exec 150 -- docker compose -f /root/lesson8/docker-compose.yml ps

# Verwachte output:
# NAME                  IMAGE                  STATUS         PORTS
# mysql-demo           mysql:8.0              Up (healthy)   0.0.0.0:3306->3306/tcp
# phpmyadmin-demo      phpmyadmin:latest      Up             0.0.0.0:8081->80/tcp
# webapp-demo          sdi-cloud-demo:1.0     Up             0.0.0.0:8080->8080/tcp
```

### Check Logs
```bash
# MySQL logs
pct exec 150 -- docker compose -f /root/lesson8/docker-compose.yml logs mysql

# All services
pct exec 150 -- docker compose -f /root/lesson8/docker-compose.yml logs
```

### Test MySQL Connection
```bash
# Connect to MySQL
pct exec 150 -- docker exec mysql-demo mysql -u sdi_user -psdi_password123 -e "SHOW DATABASES;"

# Check tables
pct exec 150 -- docker exec mysql-demo mysql -u sdi_user -psdi_password123 sdi_cloud_db -e "SHOW TABLES;"

# Query data
pct exec 150 -- docker exec mysql-demo mysql -u sdi_user -psdi_password123 sdi_cloud_db -e "SELECT * FROM users;"
```

### Test Web Interfaces
```bash
# Test webapp
curl http://10.24.27.150:8080/

# Access phpMyAdmin in browser
# http://10.24.27.150:8081
# Login: root / rootpassword123
```

---

## 📸 Screenshots voor Beoordeling

Maak screenshots van:
1. ✅ `docker compose version` op alle 3 nodes
2. ✅ `docker compose ps` output
3. ✅ `docker compose logs` output
4. ✅ phpMyAdmin interface met database
5. ✅ Webapp response

---

## 🔧 Docker Compose Commands

### Basis Commands
```bash
# Start services
docker compose up -d

# Stop services
docker compose down

# View logs
docker compose logs -f

# List services
docker compose ps

# Restart service
docker compose restart mysql

# View resource usage
docker compose stats
```

### Advanced Commands
```bash
# Rebuild images
docker compose build

# Pull latest images
docker compose pull

# Remove volumes too
docker compose down -v

# Scale service
docker compose up -d --scale webapp=3
```

---

## 🎯 Compose File Uitleg

### Services
```yaml
services:
  mysql:
    image: mysql:8.0              # Which image
    environment:                   # Environment vars
      MYSQL_ROOT_PASSWORD: xxx
    ports:                         # Port mapping
      - "3306:3306"
    volumes:                       # Data persistence
      - mysql_data:/var/lib/mysql
    networks:                      # Custom network
      - app_network
    healthcheck:                   # Health monitoring
      test: ["CMD", "mysqladmin", "ping"]
```

### Dependencies
```yaml
webapp:
  depends_on:
    mysql:
      condition: service_healthy  # Wait for MySQL to be healthy
```

### Volumes
```yaml
volumes:
  mysql_data:
    driver: local                 # Named volume for persistence
```

---

## 🐛 Troubleshooting

### Services won't start
```bash
# Check what's wrong
pct exec 150 -- docker compose -f /root/lesson8/docker-compose.yml logs

# Check if ports are available
pct exec 150 -- netstat -tulpn | grep -E "3306|8080|8081"
```

### MySQL not healthy
```bash
# Check MySQL logs
pct exec 150 -- docker logs mysql-demo

# Check if MySQL is really running
pct exec 150 -- docker exec mysql-demo mysqladmin ping -h localhost -u root -prootpassword123
```

### Volume permission issues
```bash
# Check volume
pct exec 150 -- docker volume inspect lesson8_mysql_data

# Remove and recreate
pct exec 150 -- docker compose -f /root/lesson8/docker-compose.yml down -v
pct exec 150 -- docker compose -f /root/lesson8/docker-compose.yml up -d
```

---

## 📚 Referenties

- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Compose File Reference](https://docs.docker.com/compose/compose-file/)
- [MySQL Docker Image](https://hub.docker.com/_/mysql)
- [phpMyAdmin Docker Image](https://hub.docker.com/_/phpmyadmin)
