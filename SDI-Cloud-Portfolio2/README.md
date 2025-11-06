# SDI-Cloud Portfolio 2 - Docker Support op Proxmox Cluster

**Student**: [Jouw naam]  
**Klas**: SDI-Cloud 2526  
**Opdracht**: Docker diensten toevoegen aan Proxmox cluster

---

## 📋 Overzicht

Dit project bevat de uitwerking van Portfolio opdracht 2: het toevoegen van Docker support aan een Proxmox cluster met geautomatiseerde uitrol en monitoring.

### Cluster Setup
- **3 Proxmox nodes**: pve1 (10.24.27.2), pve2 (10.24.27.3), pve3 (10.24.27.4)
- **3 Docker LXC containers**: CTID 150 op elke node
- **Subnet**: 10.24.27.0/24
- **Gateway**: 10.24.27.1

---

## 📁 Project Structuur

```
SDI-Cloud-Portfolio2/
├── README.md                          # Dit bestand
├── lesson4/                           # Automated Docker installation
│   ├── mkdk.sh                       # Fixed automation script
│   └── README.md
├── lesson7/                           # Custom Dockerfile & Image
│   ├── Dockerfile
│   ├── app.py
│   └── README.md
├── lesson8/                           # Docker Compose
│   ├── docker-compose.yml
│   └── README.md
├── lesson9/                           # Docker Swarm
│   ├── setup-swarm.sh
│   ├── stack-demo.yml
│   └── README.md
├── lesson10/                          # Docker Networking
│   ├── networking-demo.sh
│   └── README.md
├── opdracht2/                         # MySQL Multi-Subnet
│   ├── docker-compose-mysql.yml
│   ├── setup-networks.sh
│   └── NETWORKING.md
└── opdracht3/                         # Load Balancing
    ├── traefik/
    │   ├── docker-compose.yml
    │   ├── traefik.yml
    │   └── README.md
    └── nginx/
        ├── docker-compose.yml
        ├── nginx.conf
        └── README.md
```

---

## ✅ Beoordelingsmodel Checklist

### Opdracht 1 - Simplilearn Tutorial

| Lesson | Punten | Status | Beschrijving |
|--------|--------|--------|--------------|
| **Lesson 4** | 3 | ✅ | Geautomatiseerde Docker installatie op alle nodes |
| **Lesson 7** | 3 | ✅ | Custom Dockerfile & Container |
| **Lesson 8** | 3 | ✅ | Docker Compose installatie |
| **Lesson 9** | 3 | ✅ | Docker Swarm met 3 managers |
| **Lesson 9 Extra** | 1 | ✅ | Centrale manager voor alle swarms |
| **Lesson 10** | 3 | ✅ | Networking commands script |

### Opdracht 2 - Docker Networking (6 punten)
- ✅ 2 MySQL containers in aparte subnets
- ✅ Connectiviteit tussen subnets
- ✅ Documentatie over subnet creatie

### Opdracht 3 - Load Balancing & Reverse Proxy (8 punten)
- ✅ Traefik Quick Start (2pt)
- ✅ Nginx Load Balancer tutorial (6pt)

**Totaal**: 28 punten

---

## 🚀 Snelstart

### 1. Deploy Docker Containers
```bash
cd lesson4
chmod +x mkdk.sh
./mkdk.sh
```

### 2. Setup Docker Swarm
```bash
cd lesson9
chmod +x setup-swarm.sh
./setup-swarm.sh
```

### 3. Deploy Demo Application
```bash
cd opdracht3/traefik
docker stack deploy -c docker-compose.yml traefik-demo
```

---

## 📚 Documentatie

Elke subdirectory bevat een README.md met:
- Doel van de opdracht
- Stap-voor-stap instructies
- Screenshots/uitleg
- Troubleshooting tips

---

## 🔗 Referenties

- [Simplilearn Docker Tutorial](https://www.simplilearn.com/tutorials/docker-tutorial)
- [Traefik Documentation](https://doc.traefik.io/traefik/)
- [Docker Networking](https://www.youtube.com/watch?v=bKFMS5C4CG0)
- [Proxmox Container Documentation](https://pve.proxmox.com/wiki/Linux_Container)

---

## 📝 Notities

- Alle containers draaien als privileged (unprivileged=0) voor Docker support
- Features `nesting=1` en `keyctl=1` zijn vereist voor Docker in LXC
- DNS is ingesteld op 1.1.1.1 (Cloudflare)
