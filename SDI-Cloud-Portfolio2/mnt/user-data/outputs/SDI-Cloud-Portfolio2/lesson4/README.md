# Lesson 4: Geautomatiseerde Docker Installatie

**Punten**: 3  
**Tutorial**: [Simplilearn Docker Tutorial - Lesson 4](https://www.simplilearn.com/tutorials/docker-tutorial)

---

## 📝 Opdracht

Installeer geautomatiseerd, op elke Proxmox node een Debian/Ubuntu host (bij voorkeur VM, LXC mag ook) met daarop Docker. Herhaal dit voor elke node in het Proxmox cluster.

---

## ✅ Wat is Gedaan

### 1. Automation Script (`mkdk.sh`)

Het script doet het volgende:
- ✅ Controleert SSH connectiviteit naar alle Proxmox nodes
- ✅ Vindt automatisch vrije CTID's en IP adressen
- ✅ Maakt LXC containers aan met:
  - Debian 12 template
  - 2GB RAM, 2 CPU cores
  - 12GB storage
  - Privileged mode (voor Docker support)
  - Features: `nesting=1, keyctl=1`
- ✅ Installeert Docker, Docker Compose in elke container
- ✅ Start en verifieert Docker service

### 2. Verbeteringen t.o.v. Origineel

**Fixed issues:**
- ✅ Volledige `-net0` parameter (was afgeknipt)
- ✅ Correcte package namen (`ca-certificates` was `ca-certifica`)
- ✅ Betere logging met timestamps
- ✅ Error handling
- ✅ Docker Compose v2 support
- ✅ Onboot flag toegevoegd

---

## 🚀 Gebruik

### Vereisten
```bash
# Check of template beschikbaar is
pveam list local | grep debian-12

# Als niet: download template
pveam download local debian-12-standard_12.12-1_amd64.tar.zst
```

### Deployment
```bash
# Maak script executable
chmod +x mkdk.sh

# Run het script
./mkdk.sh
```

### Verwachte Output
```
[2025-10-30 14:30:00] [INFO] =========================================
[2025-10-30 14:30:00] [INFO] SDI-Cloud Portfolio 2 - Lesson 4
[2025-10-30 14:30:00] [INFO] Automated Docker LXC Deployment
[2025-10-30 14:30:00] [INFO] =========================================
[2025-10-30 14:30:01] [SUCCESS] pve1 (10.24.27.2) is reachable via SSH
[2025-10-30 14:30:02] [SUCCESS] pve2 (10.24.27.3) is reachable via SSH
[2025-10-30 14:30:03] [SUCCESS] pve3 (10.24.27.4) is reachable via SSH
...
[2025-10-30 14:35:00] [SUCCESS] DEPLOYMENT COMPLETE!

Docker Containers:
  pve1: CT 150 @ 10.24.27.150
  pve2: CT 150 @ 10.24.27.151
  pve3: CT 150 @ 10.24.27.152
```

---

## 🧪 Verificatie

### Check Container Status
```bash
# Op alle nodes
pct list | grep docker
```

### Test Docker Installatie
```bash
# Lokaal (pve1)
pct exec 150 -- docker --version
pct exec 150 -- docker compose version

# Remote (pve2)
ssh root@10.24.27.3 "pct exec 150 -- docker --version"

# Remote (pve3)
ssh root@10.24.27.4 "pct exec 150 -- docker --version"
```

### Test Docker Functionaliteit
```bash
# Run hello-world container
pct exec 150 -- docker run hello-world

# Check running containers
pct exec 150 -- docker ps -a
```

---

## 📸 Screenshots

Voor de beoordeling moet je screenshots/screen recordings maken van:
1. ✅ Het uitvoeren van `mkdk.sh`
2. ✅ Docker versie check op alle 3 nodes
3. ✅ `docker run hello-world` uitvoer
4. ✅ `pct list` output met docker containers

---

## 🔧 Configuratie

### Belangrijke Settings

```bash
# Container Features
-features "nesting=1,keyctl=1"
# ^ Vereist voor Docker in LXC

# Unprivileged
-unprivileged 0
# ^ Privileged mode (0 = privileged, 1 = unprivileged)
# Docker werkt beter in privileged LXC

# Network
-net0 "name=eth0,bridge=vmbr0,ip=10.24.27.150/24,gw=10.24.27.1"
```

### Waarom LXC i.p.v. VM?
- ✅ Sneller: seconden i.p.v. minuten boot time
- ✅ Minder overhead: native performance
- ✅ Minder resources: geen aparte kernel
- ⚠️ Let op: moet privileged zijn voor Docker

---

## 🐛 Troubleshooting

### Container start niet
```bash
# Check logs
pct status 150
journalctl -xe

# Handmatig starten
pct start 150
```

### Docker installeert niet
```bash
# Check internet connectivity
pct exec 150 -- ping -c3 1.1.1.1

# Check DNS
pct exec 150 -- cat /etc/resolv.conf

# Handmatig fixen
pct exec 150 -- bash
echo "nameserver 1.1.1.1" > /etc/resolv.conf
apt-get update
```

### Permission denied errors
```bash
# Check if container is privileged
pct config 150 | grep unprivileged
# Should show: unprivileged: 0

# Check features
pct config 150 | grep features
# Should show: features: keyctl=1,nesting=1
```

---

## 📚 Referenties

- [Proxmox LXC Documentation](https://pve.proxmox.com/wiki/Linux_Container)
- [Docker in LXC](https://docs.docker.com/engine/install/debian/)
- [Simplilearn Docker Tutorial](https://www.simplilearn.com/tutorials/docker-tutorial)
