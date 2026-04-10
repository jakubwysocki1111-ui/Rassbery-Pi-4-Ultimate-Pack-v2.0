#!/bin/bash
# =============================================================================
#  00_install.sh — instalacja systemu, Docker, firewall
#  Uruchom jako: sudo bash scripts/00_install.sh
# =============================================================================

set -e
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log()  { echo -e "${GREEN}[OK]${NC} $1"; }
warn() { echo -e "${YELLOW}[!!]${NC} $1"; }
info() { echo -e "${BLUE}[..]${NC} $1"; }
fail() { echo -e "${RED}[ERR]${NC} $1"; exit 1; }

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║        pi-kit — instalacja systemu       ║"
echo "║        Raspberry Pi 4 (8 GB RAM)         ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# Sprawdź czy root
[[ $EUID -ne 0 ]] && fail "Uruchom jako root: sudo bash $0"

# Sprawdź architekturę
ARCH=$(uname -m)
info "Architektura: $ARCH"
[[ "$ARCH" != "aarch64" ]] && warn "Nie wykryto arm64 — kontynuuję, ale skrypt jest zoptymalizowany pod Pi 4"

# ---------------------------------------------------------------------------
#  1. Aktualizacja systemu
# ---------------------------------------------------------------------------
info "Aktualizacja systemu..."
apt-get update -qq
apt-get upgrade -y -qq
log "System zaktualizowany"

# ---------------------------------------------------------------------------
#  2. Wymagane pakiety
# ---------------------------------------------------------------------------
info "Instalacja wymaganych pakietów..."
apt-get install -y -qq \
    curl wget git nano htop \
    ca-certificates gnupg lsb-release \
    ufw fail2ban \
    python3 python3-pip \
    jq unzip net-tools
log "Pakiety zainstalowane"

# ---------------------------------------------------------------------------
#  3. Docker
# ---------------------------------------------------------------------------
if command -v docker &>/dev/null; then
    warn "Docker już zainstalowany ($(docker --version))"
else
    info "Instalacja Docker..."
    curl -fsSL https://get.docker.com | sh
    log "Docker zainstalowany"
fi

# Dodaj bieżącego użytkownika do grupy docker
REAL_USER=${SUDO_USER:-$(logname 2>/dev/null || echo pi)}
usermod -aG docker "$REAL_USER" 2>/dev/null || true
log "Użytkownik $REAL_USER dodany do grupy docker"

# Włącz Docker przy starcie
systemctl enable docker --quiet
systemctl start docker
log "Docker uruchomiony"

# ---------------------------------------------------------------------------
#  4. Docker Compose plugin (v2)
# ---------------------------------------------------------------------------
if docker compose version &>/dev/null; then
    warn "Docker Compose już dostępny ($(docker compose version))"
else
    info "Instalacja Docker Compose plugin..."
    apt-get install -y -qq docker-compose-plugin
    log "Docker Compose zainstalowany"
fi

# ---------------------------------------------------------------------------
#  5. Firewall (UFW)
# ---------------------------------------------------------------------------
info "Konfiguracja firewall UFW..."
ufw --force reset > /dev/null
ufw default deny incoming > /dev/null
ufw default allow outgoing > /dev/null

# Podstawowe porty
ufw allow ssh         comment 'SSH'           > /dev/null
ufw allow 80/tcp      comment 'HTTP (NPM)'    > /dev/null
ufw allow 443/tcp     comment 'HTTPS (NPM)'   > /dev/null
ufw allow 81/tcp      comment 'NPM Admin'     > /dev/null
ufw allow 53/tcp      comment 'DNS Pi-Hole'   > /dev/null
ufw allow 53/udp      comment 'DNS Pi-Hole'   > /dev/null

# Porty wewnętrzne (tylko sieć lokalna)
ufw allow from 192.168.0.0/16 to any port 7575  comment 'Homarr'        > /dev/null
ufw allow from 192.168.0.0/16 to any port 9000  comment 'Portainer'     > /dev/null
ufw allow from 192.168.0.0/16 to any port 8053  comment 'Pi-Hole admin' > /dev/null
ufw allow from 192.168.0.0/16 to any port 8082  comment 'Vaultwarden'   > /dev/null
ufw allow from 192.168.0.0/16 to any port 8083  comment 'Nextcloud'     > /dev/null
ufw allow from 192.168.0.0/16 to any port 8085  comment 'FileBrowser'   > /dev/null
ufw allow from 192.168.0.0/16 to any port 3000  comment 'Grafana'       > /dev/null
ufw allow from 192.168.0.0/16 to any port 9090  comment 'Prometheus'    > /dev/null
ufw allow from 192.168.0.0/16 to any port 8123  comment 'Home Assistant'> /dev/null
ufw allow from 192.168.0.0/16 to any port 9443  comment 'Portainer HTTPS'> /dev/null

ufw --force enable > /dev/null
log "Firewall skonfigurowany"

# ---------------------------------------------------------------------------
#  6. Optymalizacja systemu dla Pi
# ---------------------------------------------------------------------------
info "Optymalizacja systemu..."

# Zmniejsz swap agresywność
if ! grep -q "vm.swappiness=10" /etc/sysctl.conf; then
    echo "vm.swappiness=10" >> /etc/sysctl.conf
fi

# Zwiększ limity otwartych plików
if ! grep -q "pi-kit" /etc/security/limits.conf; then
    cat >> /etc/security/limits.conf << 'EOF'
# pi-kit
* soft nofile 65536
* hard nofile 65536
EOF
fi

# Wyłącz zbędne serwisy
systemctl disable bluetooth 2>/dev/null || true
systemctl disable avahi-daemon 2>/dev/null || true

log "System zoptymalizowany"

# ---------------------------------------------------------------------------
#  7. Tworzenie struktury katalogów
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
info "Tworzenie struktury katalogów w $SCRIPT_DIR..."

mkdir -p "$SCRIPT_DIR/docker/"{homarr/configs,homarr/icons,filebrowser,prometheus,grafana/provisioning/{datasources,dashboards},cloudflare-ddns,fail2ban/data}

# Ustaw właściciela
chown -R "$REAL_USER:$REAL_USER" "$SCRIPT_DIR" 2>/dev/null || true
log "Katalogi utworzone"

# ---------------------------------------------------------------------------
#  Podsumowanie
# ---------------------------------------------------------------------------
echo ""
echo "╔══════════════════════════════════════════╗"
echo "║           Instalacja zakończona!         ║"
echo "╚══════════════════════════════════════════╝"
echo ""
log "Kolejny krok: bash scripts/01_configure.sh"
echo ""
warn "WAŻNE: Wyloguj się i zaloguj ponownie żeby Docker działał bez sudo!"
echo ""
