#!/bin/bash
# =============================================================================
#  02_start.sh — pobierz obrazy Docker i uruchom kontenery
#  Uruchom jako: bash scripts/02_start.sh
# =============================================================================

set -e
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log()  { echo -e "${GREEN}[OK]${NC} $1"; }
warn() { echo -e "${YELLOW}[!!]${NC} $1"; }
info() { echo -e "${BLUE}[..]${NC} $1"; }
fail() { echo -e "${RED}[ERR]${NC} $1"; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_FILE="$SCRIPT_DIR/docker/docker-compose.yml"
ENV_FILE="$SCRIPT_DIR/docker/.env"

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║       pi-kit — uruchamianie stack        ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# Sprawdź zależności
command -v docker &>/dev/null || fail "Docker nie jest zainstalowany! Uruchom najpierw 00_install.sh"
[[ ! -f "$COMPOSE_FILE" ]] && fail "Brak docker-compose.yml!"
[[ ! -f "$ENV_FILE" ]] && fail "Brak docker/.env! Uruchom najpierw 01_configure.sh"

# ---------------------------------------------------------------------------
#  Wolna pamięć
# ---------------------------------------------------------------------------
FREE_MB=$(free -m | awk '/^Mem:/ {print $7}')
info "Dostępna RAM: ${FREE_MB} MB"
if [[ $FREE_MB -lt 1000 ]]; then
    warn "Mało wolnej pamięci (${FREE_MB} MB). Zalecane min. 1 GB przed startem."
fi

# ---------------------------------------------------------------------------
#  Pobierz obrazy
# ---------------------------------------------------------------------------
info "Pobieranie obrazów Docker (może potrwać kilka minut przy pierwszym uruchomieniu)..."
cd "$SCRIPT_DIR/docker"
docker compose pull --quiet
log "Obrazy pobrane"

# ---------------------------------------------------------------------------
#  Uruchom stack
# ---------------------------------------------------------------------------
info "Uruchamianie kontenerów..."
docker compose up -d --remove-orphans

# Poczekaj chwilę
sleep 5

# ---------------------------------------------------------------------------
#  Sprawdź status
# ---------------------------------------------------------------------------
echo ""
info "Status kontenerów:"
echo ""
docker compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"
echo ""

# Policz uruchomione
RUNNING=$(docker compose ps --status running -q | wc -l)
TOTAL=$(docker compose ps -q | wc -l)

if [[ $RUNNING -eq $TOTAL ]]; then
    log "Wszystkie $TOTAL kontenery uruchomione!"
else
    warn "$RUNNING/$TOTAL kontenerów uruchomionych. Sprawdź: bash scripts/03_verify.sh"
fi

# ---------------------------------------------------------------------------
#  Wyświetl adresy dostępu
# ---------------------------------------------------------------------------
set -a; source "$ENV_FILE"; set +a
IP="${PI_IP:-$(hostname -I | awk '{print $1}')}"

echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║                    Twoje usługi są dostępne!                ║"
echo "╠══════════════════════════════════════════════════════════════╣"
printf "║  %-25s  http://%-30s║\n" "Homarr (dashboard)"       "${IP}:7575"
printf "║  %-25s  http://%-30s║\n" "Portainer (Docker)"        "${IP}:9000"
printf "║  %-25s  http://%-30s║\n" "Pi-Hole (DNS)"             "${IP}:8053/admin"
printf "║  %-25s  http://%-30s║\n" "NGINX Proxy Manager"       "${IP}:81"
printf "║  %-25s  http://%-30s║\n" "Nextcloud"                 "${IP}:8083"
printf "║  %-25s  http://%-30s║\n" "Vaultwarden"               "${IP}:8082"
printf "║  %-25s  http://%-30s║\n" "Home Assistant"            "${IP}:8123"
printf "║  %-25s  http://%-30s║\n" "Grafana"                   "${IP}:3000"
printf "║  %-25s  http://%-30s║\n" "File Browser"              "${IP}:8085"
echo "╠══════════════════════════════════════════════════════════════╣"
echo "║  Uruchom 03_verify.sh żeby sprawdzić zdrowie usług          ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""
info "Kolejny krok: bash scripts/03_verify.sh"
echo ""
