# 🚀 Quick Start Guide

Deze guide helpt je om snel aan de slag te gaan met het SDI-Cloud Portfolio 2 project.

---

## ⚡ Snelstart (15 minuten)

### 1. Kopieer Alle Bestanden naar je Proxmox Host

```bash
# Van je lokale machine (waar de bestanden staan)
scp -r SDI-Cloud-Portfolio2 root@10.24.27.2:/root/
```

### 2. Deploy Docker Containers (Lesson 4)

```bash
# SSH naar pve1
ssh root@10.24.27.2

# Run het automation script
cd /root/SDI-Cloud-Portfolio2/lesson4
chmod +x mkdk.sh
./mkdk.sh

# Dit duurt ~5-10 minuten
```

### 3. Setup Docker Swarm (Lesson 9)

```bash
# Kopieer script naar container
pct push 150 /root/SDI-Cloud-Portfolio2/lesson9/setup-swarm.sh /root/lesson9/setup-swarm.sh

# Run setup
pct exec 150 -- chmod +x /root/lesson9/setup-swarm.sh
pct exec 150 -- /root/lesson9/setup-swarm.sh

# Dit duurt ~3-5 minuten
```

### 4. Deploy Demo Applicaties

```bash
# Lesson 7: Custom Docker Image
cd /root/SDI-Cloud-Portfolio2/lesson7
pct push 150 Dockerfile /root/lesson7/Dockerfile
pct push 150 app.py /root/lesson7/app.py
pct push 150 requirements.txt /root/lesson7/requirements.txt
pct exec 150 -- docker build -t sdi-cloud-demo:1.0 /root/lesson7/

# Lesson 8: Docker Compose
cd /root/SDI-Cloud-Portfolio2/lesson8
pct push 150 docker-compose.yml /root/lesson8/docker-compose.yml
pct exec 150 -- bash -c "cd /root/lesson8 && docker compose up -d"

# Opdracht 3: Traefik
cd /root/SDI-Cloud-Portfolio2/opdracht3/traefik
pct push 150 traefik.yml /root/opdracht3/traefik/traefik.yml
pct push 150 docker-compose.yml /root/opdracht3/traefik/docker-compose.yml
pct exec 150 -- docker stack deploy -c /root/opdracht3/traefik/docker-compose.yml traefik
```

---

## 📋 Checklist voor Beoordeling

### Lesson 4 (3pt): Docker Installatie
- [ ] Screenshot van `mkdk.sh` execution
- [ ] Screenshot van `pct list | grep docker`
- [ ] Screenshot van `docker --version` op alle 3 nodes

### Lesson 7 (3pt): Dockerfile
- [ ] Screenshot van `docker build` output
- [ ] Screenshot van `docker images`
- [ ] Screenshot van `docker ps` met running container
- [ ] Screenshot van `curl` output

### Lesson 8 (3pt): Docker Compose
- [ ] Screenshot van `docker compose up -d`
- [ ] Screenshot van `docker compose ps`
- [ ] Screenshot van phpMyAdmin interface

### Lesson 9 (3pt + 1pt extra): Docker Swarm
- [ ] Screenshot van `docker node ls` (3 managers)
- [ ] Screenshot van `docker service ls`
- [ ] Screenshot van `docker service ps`
- [ ] Screenshot van Visualizer (http://10.24.27.150:9090)

### Lesson 10 (3pt): Networking
- [ ] Screenshot van networking script execution
- [ ] Screenshot van `docker network ls`
- [ ] Screenshot van ping tests

### Opdracht 2 (6pt): MySQL Subnets
- [ ] Screenshot van `docker network inspect` beide subnets
- [ ] Screenshot van connectivity tests
- [ ] Screenshot van MySQL verbinding
- [ ] Markdown file met uitleg

### Opdracht 3a (2pt): Traefik
- [ ] Screenshot van Traefik dashboard
- [ ] Screenshot van load balancing test
- [ ] Markdown file met uitleg reverse proxy

### Opdracht 3b (6pt): Nginx Load Balancer
- [ ] Screenshot van deployment
- [ ] Screenshot van load distribution tests
- [ ] Screen recording van scaling demo
- [ ] Markdown file met tutorial stappen

---

## 🔗 Toegang tot Services

Na deployment zijn deze services beschikbaar:

| Service | URL | Beschrijving |
|---------|-----|--------------|
| **Custom App** | http://10.24.27.150:8080 | Flask demo app |
| **phpMyAdmin** | http://10.24.27.150:8081 | MySQL web interface |
| **Traefik Dashboard** | http://10.24.27.150:8080 | Reverse proxy dashboard |
| **Whoami Service** | http://10.24.27.150/whoami | Load balanced demo |
| **Nginx LB** | http://10.24.27.150:8888 | Nginx load balancer |
| **Visualizer** | http://10.24.27.150:9090 | Swarm visualizer |

---

## 🐛 Troubleshooting

### Docker container start niet
```bash
pct start 150
pct exec 150 -- systemctl status docker
```

### Swarm init faalt
```bash
pct exec 150 -- docker swarm leave --force
# Run setup-swarm.sh opnieuw
```

### Services niet bereikbaar
```bash
# Check services
pct exec 150 -- docker service ls

# Check logs
pct exec 150 -- docker service logs <service-name>

# Check networks
pct exec 150 -- docker network ls
```

### Ports al in gebruik
```bash
# Check wat port gebruikt
pct exec 150 -- netstat -tulpn | grep :8080

# Stop conflicterende service
pct exec 150 -- docker stop <container-id>
```

---

## 📚 Volledige Documentatie

Elke lesson heeft een uitgebreide README:
- `lesson4/README.md` - Docker installatie
- `lesson7/README.md` - Dockerfiles
- `lesson8/README.md` - Docker Compose
- `lesson9/README.md` - Docker Swarm
- `lesson10/README.md` - Networking
- `opdracht2/NETWORKING.md` - MySQL subnets
- `opdracht3/traefik/README.md` - Traefik
- `opdracht3/nginx/README.md` - Nginx LB

---

## ⏱️ Tijdsschatting

| Onderdeel | Tijd |
|-----------|------|
| Lesson 4 | 15 min |
| Lesson 7 | 20 min |
| Lesson 8 | 15 min |
| Lesson 9 | 20 min |
| Lesson 10 | 15 min |
| Opdracht 2 | 30 min |
| Opdracht 3a | 20 min |
| Opdracht 3b | 30 min |
| Screenshots/Docs | 60 min |
| **TOTAAL** | **~3.5 uur** |

---

## 💡 Tips

1. **Maak screenshots terwijl je bezig bent** - niet achteraf!
2. **Test alles voordat je screenshots maakt** - zorg dat het werkt
3. **Gebruik screen recording** voor complexere demo's
4. **Commit regelmatig naar Git** als je een repository gebruikt
5. **Backup je configs** voordat je dingen verandert

---

## ✅ Final Check

Voordat je inlevert:
- [ ] Alle scripts runnen zonder errors
- [ ] Alle services zijn bereikbaar
- [ ] Alle screenshots zijn duidelijk leesbaar
- [ ] README.md is compleet
- [ ] Markdown bestanden zijn netjes geformatteerd
- [ ] Screen recordings zijn opgenomen
- [ ] Alles is gecommit naar repository (als je Git gebruikt)

---

**Succes met je portfolio opdracht!** 🎉
