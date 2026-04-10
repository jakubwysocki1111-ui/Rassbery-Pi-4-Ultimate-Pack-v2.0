#!/bin/bash
# =============================================================================
#  01_configure.sh — auto-konfiguracja, wykrycie IP, walidacja .env
#  Uruchom jako: bash scripts/01_configure.sh
# =============================================================================

set -e
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log()  { echo -e "${GREEN}[OK]${NC} $1"; }
warn() { echo -e "${YELLOW}[!!]${NC} $1"; }
info() { echo -e "${BLUE}[..]${NC} $1"; }
fail() { echo -e "${RED}[ERR]${NC} $1"; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$SCRIPT_DIR/docker/.env"

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║        pi-kit — konfiguracja             ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ---------------------------------------------------------------------------
#  1. Sprawdź plik .env
# ---------------------------------------------------------------------------
[[ ! -f "$ENV_FILE" ]] && fail "Brak pliku docker/.env — skopiuj docker/.env.example i wypełnij!"

# Załaduj zmienne
set -a; source "$ENV_FILE"; set +a

# Sprawdź domyślne hasła
ERRORS=0
check_password() {
    local name=$1 value=$2
    if [[ "$value" == *"zmien_mnie"* ]] || [[ -z "$value" ]]; then
        warn "Hasło '$name' nie zostało zmienione! Otwórz docker/.env i ustaw własne."
        ERRORS=$((ERRORS+1))
    fi
}

check_password "ADMIN_PASSWORD"          "$ADMIN_PASSWORD"
check_password "NEXTCLOUD_ADMIN_PASSWORD" "$NEXTCLOUD_ADMIN_PASSWORD"
check_password "NEXTCLOUD_DB_PASSWORD"   "$NEXTCLOUD_DB_PASSWORD"
check_password "MYSQL_ROOT_PASSWORD"     "$MYSQL_ROOT_PASSWORD"
check_password "VAULTWARDEN_ADMIN_TOKEN" "$VAULTWARDEN_ADMIN_TOKEN"
check_password "GRAFANA_ADMIN_PASSWORD"  "$GRAFANA_ADMIN_PASSWORD"
check_password "PIHOLE_WEB_PASSWORD"     "$PIHOLE_WEB_PASSWORD"

if [[ $ERRORS -gt 0 ]]; then
    echo ""
    fail "Zmień $ERRORS niezmienionych haseł w docker/.env przed kontynuowaniem!"
fi
log "Hasła wyglądają dobrze"

# ---------------------------------------------------------------------------
#  2. Auto-wykrycie IP
# ---------------------------------------------------------------------------
info "Wykrywanie lokalnego adresu IP..."
DETECTED_IP=$(hostname -I | awk '{print $1}')

if [[ "$PI_IP" == "192.168.1.100" ]]; then
    warn "PI_IP w .env to domyślne 192.168.1.100, wykryto: $DETECTED_IP"
    read -p "   Czy zaktualizować PI_IP na $DETECTED_IP? [T/n]: " confirm
    if [[ "$confirm" != "n" && "$confirm" != "N" ]]; then
        sed -i "s/PI_IP=192.168.1.100/PI_IP=$DETECTED_IP/" "$ENV_FILE"
        log "PI_IP zaktualizowane na $DETECTED_IP"
    fi
else
    log "PI_IP ustawione na: $PI_IP"
fi

# ---------------------------------------------------------------------------
#  3. Generuj konfigurację Cloudflare DDNS
# ---------------------------------------------------------------------------
info "Generowanie konfiguracji Cloudflare DDNS..."
mkdir -p "$SCRIPT_DIR/docker/cloudflare-ddns"

if [[ "$CF_API_TOKEN" == "twoj_cloudflare_api_token" ]]; then
    warn "CF_API_TOKEN nie ustawiony — pomijam konfigurację Cloudflare DDNS"
    warn "Ustaw CF_API_TOKEN, CF_ZONE_ID i CF_RECORD_NAME w docker/.env"
else
    cat > "$SCRIPT_DIR/docker/cloudflare-ddns/config.json" << EOF
{
    "cloudflare": [
        {
            "authentication": {
                "api_token": "${CF_API_TOKEN}"
            },
            "zone_id": "${CF_ZONE_ID}",
            "subdomains": [
                {
                    "name": "${CF_RECORD_NAME}",
                    "proxied": false
                }
            ]
        }
    ],
    "a": true,
    "aaaa": false,
    "purgeUnknownRecords": false,
    "ttl": 300
}
EOF
    log "Konfiguracja Cloudflare DDNS wygenerowana"
fi

# ---------------------------------------------------------------------------
#  4. Konfiguracja Prometheus
# ---------------------------------------------------------------------------
info "Generowanie konfiguracji Prometheus..."
mkdir -p "$SCRIPT_DIR/docker/prometheus"

cat > "$SCRIPT_DIR/docker/prometheus/prometheus.yml" << EOF
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  - job_name: 'raspberry-pi'
    static_configs:
      - targets: ['node-exporter:9100']
        labels:
          instance: 'raspberry-pi-4'

  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']
EOF
log "Konfiguracja Prometheus wygenerowana"

# ---------------------------------------------------------------------------
#  5. Konfiguracja Grafana (auto-datasource)
# ---------------------------------------------------------------------------
info "Generowanie konfiguracji Grafana..."
mkdir -p "$SCRIPT_DIR/docker/grafana/provisioning/datasources"
mkdir -p "$SCRIPT_DIR/docker/grafana/provisioning/dashboards"

cat > "$SCRIPT_DIR/docker/grafana/provisioning/datasources/prometheus.yml" << EOF
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true
    editable: false
EOF

cat > "$SCRIPT_DIR/docker/grafana/provisioning/dashboards/dashboards.yml" << EOF
apiVersion: 1
providers:
  - name: 'default'
    orgId: 1
    folder: ''
    type: file
    disableDeletion: false
    options:
      path: /etc/grafana/provisioning/dashboards
EOF
log "Konfiguracja Grafana wygenerowana"

# ---------------------------------------------------------------------------
#  6. Konfiguracja File Browser
# ---------------------------------------------------------------------------
info "Generowanie konfiguracji File Browser..."
cat > "$SCRIPT_DIR/docker/filebrowser/settings.json" << EOF
{
    "port": 80,
    "baseURL": "",
    "address": "",
    "log": "stdout",
    "database": "/database/filebrowser.db",
    "root": "/srv"
}
EOF
log "Konfiguracja File Browser wygenerowana"

# ---------------------------------------------------------------------------
#  7. Konfiguracja Homarr (starter)
# ---------------------------------------------------------------------------
info "Generowanie startowej konfiguracji Homarr..."
mkdir -p "$SCRIPT_DIR/docker/homarr/configs"

cat > "$SCRIPT_DIR/docker/homarr/configs/default.json" << 'HOMARR_EOF'
{
  "schemaVersion": 1,
  "configProperties": {
    "name": "Pi-Kit Dashboard"
  },
  "categories": [],
  "wrappers": [
    {
      "id": "wrapper-1",
      "position": 0,
      "apps": [
        {
          "id": "portainer",
          "name": "Portainer",
          "url": "http://PI_IP_PLACEHOLDER:9000",
          "appearance": { "iconUrl": "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/portainer.png" },
          "behaviour": { "isOpeningNewTab": true }
        },
        {
          "id": "pihole",
          "name": "Pi-Hole",
          "url": "http://PI_IP_PLACEHOLDER:8053/admin",
          "appearance": { "iconUrl": "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/pi-hole.png" },
          "behaviour": { "isOpeningNewTab": true }
        },
        {
          "id": "nextcloud",
          "name": "Nextcloud",
          "url": "http://PI_IP_PLACEHOLDER:8083",
          "appearance": { "iconUrl": "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/nextcloud.png" },
          "behaviour": { "isOpeningNewTab": true }
        },
        {
          "id": "vaultwarden",
          "name": "Vaultwarden",
          "url": "http://PI_IP_PLACEHOLDER:8082",
          "appearance": { "iconUrl": "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/vaultwarden.png" },
          "behaviour": { "isOpeningNewTab": true }
        },
        {
          "id": "grafana",
          "name": "Grafana",
          "url": "http://PI_IP_PLACEHOLDER:3000",
          "appearance": { "iconUrl": "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/grafana.png" },
          "behaviour": { "isOpeningNewTab": true }
        },
        {
          "id": "homeassistant",
          "name": "Home Assistant",
          "url": "http://PI_IP_PLACEHOLDER:8123",
          "appearance": { "iconUrl": "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/home-assistant.png" },
          "behaviour": { "isOpeningNewTab": true }
        },
        {
          "id": "nginx-proxy-manager",
          "name": "NGINX Proxy Manager",
          "url": "http://PI_IP_PLACEHOLDER:81",
          "appearance": { "iconUrl": "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/nginx-proxy-manager.png" },
          "behaviour": { "isOpeningNewTab": true }
        },
        {
          "id": "filebrowser",
          "name": "File Browser",
          "url": "http://PI_IP_PLACEHOLDER:8085",
          "appearance": { "iconUrl": "https://cdn.jsdelivr.net/gh/walkxcode/dashboard-icons/png/filebrowser.png" },
          "behaviour": { "isOpeningNewTab": true }
        }
      ]
    }
  ],
  "widgets": []
}
HOMARR_EOF

# Podmień placeholder IP
sed -i "s/PI_IP_PLACEHOLDER/${DETECTED_IP:-192.168.1.100}/g" "$SCRIPT_DIR/docker/homarr/configs/default.json"
log "Konfiguracja Homarr wygenerowana z IP: ${DETECTED_IP:-192.168.1.100}"

# ---------------------------------------------------------------------------
#  Podsumowanie
# ---------------------------------------------------------------------------
echo ""
echo "╔══════════════════════════════════════════╗"
echo "║         Konfiguracja zakończona!         ║"
echo "╚══════════════════════════════════════════╝"
echo ""
log "Wykryte IP: ${DETECTED_IP:-nieznane}"
log "Pliki konfiguracyjne wygenerowane"
echo ""
info "Kolejny krok: bash scripts/02_start.sh"
echo ""
