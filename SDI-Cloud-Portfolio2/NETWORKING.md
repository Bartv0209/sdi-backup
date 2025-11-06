# Opdracht 2: Docker Networking - MySQL Multi-Subnet

**Punten**: 6  
**Video**: [Docker networking is crazy](https://www.youtube.com/watch?v=bKFMS5C4CG0)

---

## 📝 Opdracht

Zet twee MySQL servers op (lesson 8). Zet elke server in een apart subnet. Controleer of je vanuit jouw eigen subnet (waar ook de Proxmox nodes opstaan) de MySQL containers kunt benaderen en of de servers elkaar kunnen benaderen. Mocht dat niet lukken, pas dan de settings aan zodat het wel kan. Script dit alles.

---

## 🌐 Netwerk Architectuur

```
┌────────────────────────────────────────────────────────────┐
│                  Docker Host (LXC Container)               │
│                                                            │
│  ┌─────────────────────┐      ┌─────────────────────┐    │
│  │   Subnet 1          │      │   Subnet 2          │    │
│  │   172.20.0.0/24     │      │   172.21.0.0/24     │    │
│  │                     │      │                     │    │
│  │  ┌──────────────┐   │      │  ┌──────────────┐   │    │
│  │  │ mysql-subnet1│   │      │  │ mysql-subnet2│   │    │
│  │  │ 172.20.0.10  │   │      │  │ 172.21.0.10  │   │    │
│  │  │ Port: 3306   │   │      │  │ Port: 3306   │   │    │
│  │  └──────────────┘   │      │  └──────────────┘   │    │
│  └─────────────────────┘      └─────────────────────┘    │
│            │                            │                 │
│            └────────────┬───────────────┘                 │
│                         │                                 │
│                  ┌──────▼──────┐                          │
│                  │ test-client │                          │
│                  │ (multi-net) │                          │
│                  └─────────────┘                          │
│                         │                                 │
│                  ┌──────▼──────┐                          │
│                  │ proxmox_net │                          │
│                  │172.22.0.0/24│                          │
│                  └──────┬──────┘                          │
└─────────────────────────┼──────────────────────────────────┘
                          │ Port Mapping
                          │ 3306 → mysql-subnet1:3306
                          │ 3307 → mysql-subnet2:3306
                          ▼
┌──────────────────────────────────────────────────────────┐
│              Proxmox Network (10.24.27.0/24)             │
│                                                          │
│  Host: 10.24.27.150 kan verbinden via:                  │
│    • mysql -h 10.24.27.150 -P 3306  (subnet1)           │
│    • mysql -h 10.24.27.150 -P 3307  (subnet2)           │
└──────────────────────────────────────────────────────────┘
```

---

## 🚀 Deployment

### Stap 1: Deploy de Stack

```bash
# Kopieer bestanden naar container
pct push 150 docker-compose-mysql.yml /root/opdracht2/docker-compose-mysql.yml
pct push 150 setup-networks.sh /root/opdracht2/setup-networks.sh

# Maak script executable
pct exec 150 -- chmod +x /root/opdracht2/setup-networks.sh

# Run setup script
pct exec 150 -- /root/opdracht2/setup-networks.sh
```

### Stap 2: Handmatig (Alternatief)

```bash
# Enter container
pct exec 150 -- bash

# Navigate to directory
cd /root/opdracht2

# Start services
docker compose -f docker-compose-mysql.yml up -d

# Check status
docker compose ps
```

---

## 🧪 Verificatie & Tests

### Test 1: Check Network Isolation

```bash
# Containers in different subnets can NOT communicate by default
pct exec 150 -- docker exec mysql-subnet1 ping -c 3 172.21.0.10
# Expected: ❌ FAILS (network isolation)
```

### Test 2: Multi-Network Container

```bash
# test-client is connected to both networks
pct exec 150 -- docker exec test-client ping -c 3 172.20.0.10
# Expected: ✅ SUCCESS

pct exec 150 -- docker exec test-client ping -c 3 172.21.0.10
# Expected: ✅ SUCCESS
```

### Test 3: Access from Proxmox Host

```bash
# Get container host IP
CONTAINER_IP=$(pct exec 150 -- hostname -I | awk '{print $1}')

# Connect to MySQL subnet1 (port 3306)
mysql -h $CONTAINER_IP -P 3306 -u user1 -ppassword1 -e "SELECT 'Connected to subnet1!' as Result;"

# Connect to MySQL subnet2 (port 3307)
mysql -h $CONTAINER_IP -P 3307 -u user2 -ppassword2 -e "SELECT 'Connected to subnet2!' as Result;"
```

### Test 4: Enable Cross-Subnet Communication

```bash
# Connect mysql-subnet1 to subnet2
pct exec 150 -- docker network connect opdracht2_subnet2 mysql-subnet1

# Now they can communicate
pct exec 150 -- docker exec mysql-subnet1 ping -c 3 172.21.0.10
# Expected: ✅ SUCCESS

# Verify mysql-subnet1 has IPs in both networks
pct exec 150 -- docker exec mysql-subnet1 hostname -I
# Output: 172.20.0.10 172.21.X.X
```

---

## 📸 Screenshots voor Beoordeling

Maak screenshots van:
1. ✅ `docker network ls` met de 3 custom networks
2. ✅ `docker network inspect` van beide subnets
3. ✅ Ping test van test-client naar beide MySQL servers (succesvol)
4. ✅ Ping test tussen MySQL servers (failed, dan enabled)
5. ✅ MySQL connectie vanaf Proxmox host
6. ✅ Output van setup-networks.sh script

---

## 📚 Waarom Meerdere Subnetten?

### Use Cases voor Multi-Subnet Docker Networking

#### 1. **Security Isolation**
```
Frontend Subnet (DMZ)     Backend Subnet (Secure)
┌────────────────┐        ┌─────────────────┐
│   Web Server   │───X────│    Database     │
│   Public       │        │    Private      │
└────────────────┘        └─────────────────┘
```
- Frontend kan NIET direct bij database
- Alleen API gateway heeft toegang tot beide

#### 2. **Multi-Tenancy**
```
Customer A Subnet          Customer B Subnet
┌────────────────┐        ┌─────────────────┐
│  App Instance  │        │  App Instance   │
│  Data isolated │        │  Data isolated  │
└────────────────┘        └─────────────────┘
```
- Elke klant in eigen geïsoleerd netwerk
- Geen risico op data leakage

#### 3. **Microservices Architecture**
```
Public Services         Internal Services        Data Layer
┌──────────────┐       ┌──────────────┐        ┌──────────┐
│   API GW     │──────▶│   Auth Svc   │───────▶│ Database │
│   Frontend   │       │   Order Svc  │        │  Cache   │
└──────────────┘       └──────────────┘        └──────────┘
```
- Verschillende security zones
- Granular network policies

#### 4. **Development vs Production**
```
Dev Subnet                Prod Subnet
┌────────────────┐       ┌─────────────────┐
│  Test DB       │       │  Production DB  │
│  Debug enabled │       │  Secured        │
└────────────────┘       └─────────────────┘
```
- Dev en prod gescheiden
- Voorkomt accidental production access

#### 5. **Compliance & Regulations**
```
PCI-DSS Compliant Net     Regular Network
┌─────────────────────┐  ┌────────────────┐
│ Payment Processing  │  │  Public Web    │
│ Encrypted, Logged   │  │  Standard      │
└─────────────────────┘  └────────────────┘
```
- Gevoelige data in apart netwerk
- Voldoet aan compliance eisen (GDPR, PCI-DSS, etc.)

---

## 🔧 Docker Network Commands

### Create Custom Subnet

```bash
# Basic subnet
docker network create \
  --driver bridge \
  --subnet 172.20.0.0/24 \
  --gateway 172.20.0.1 \
  my-subnet

# Advanced subnet with IP range
docker network create \
  --driver bridge \
  --subnet 172.20.0.0/24 \
  --gateway 172.20.0.1 \
  --ip-range 172.20.0.128/25 \
  --opt com.docker.network.bridge.name=br-custom \
  my-advanced-subnet
```

### Assign Static IP

```bash
# Run container with static IP
docker run -d \
  --name mysql \
  --network my-subnet \
  --ip 172.20.0.10 \
  mysql:8.0
```

### Multi-Network Container

```bash
# Create container
docker run -d --name multi --network net1 nginx

# Connect to additional networks
docker network connect net2 multi
docker network connect net3 multi

# Container now has IPs in all 3 networks
docker inspect multi --format='{{json .NetworkSettings.Networks}}'
```

---

## 🎯 Praktische Voorbeelden

### Voorbeeld 1: Web + DB Isolation

```yaml
version: '3.8'
services:
  web:
    image: nginx
    networks:
      - frontend
      - backend
    ports:
      - "80:80"
  
  api:
    image: my-api
    networks:
      - backend
      - database
  
  db:
    image: mysql
    networks:
      - database
    # Database is ONLY accessible via backend/database network

networks:
  frontend:
    driver: bridge
    ipam:
      config:
        - subnet: 172.30.0.0/24
  
  backend:
    driver: bridge
    ipam:
      config:
        - subnet: 172.31.0.0/24
  
  database:
    driver: bridge
    internal: true  # No external access!
    ipam:
      config:
        - subnet: 172.32.0.0/24
```

### Voorbeeld 2: Firewall Rules

```bash
# Create subnet with specific rules
docker network create \
  --driver bridge \
  --subnet 192.168.100.0/24 \
  --opt "com.docker.network.bridge.enable_ip_masquerade=true" \
  --opt "com.docker.network.bridge.enable_icc=false" \
  isolated-net

# enable_icc=false = No inter-container communication
# Containers can ONLY reach outside, not each other
```

---

## 🐛 Troubleshooting

### Containers kunnen elkaar niet bereiken

**Probleem**: Containers in verschillende netwerken
```bash
# Check welke netwerken een container gebruikt
docker inspect <container> --format='{{json .NetworkSettings.Networks}}'
```

**Oplossing**:
```bash
# Verbind container met beide netwerken
docker network connect network2 container1
```

### IP conflict

**Probleem**: Subnet overlapt met bestaand netwerk
```bash
# Check alle subnets
docker network ls
docker network inspect <network> | grep Subnet
```

**Oplossing**: Gebruik ander subnet range
```bash
docker network create --subnet 172.25.0.0/24 new-net
```

### Port mapping werkt niet

**Probleem**: Port al in gebruik
```bash
# Check welke ports in gebruik zijn
netstat -tulpn | grep :3306
```

**Oplossing**: Gebruik andere host port
```bash
# Map to different port
docker run -p 3307:3306 mysql
```

---

## 📚 Referenties

- [Docker Networking Deep Dive](https://www.youtube.com/watch?v=bKFMS5C4CG0)
- [Docker Network Drivers](https://docs.docker.com/network/drivers/)
- [Bridge Network Tutorial](https://docs.docker.com/network/bridge/)
- [Container Networking](https://docs.docker.com/config/containers/container-networking/)
