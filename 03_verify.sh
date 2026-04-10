#!/bin/bash
# =============================================================================
#  03_verify.sh — sprawdź czy wszystkie usługi żyją i odpowiadają
#  Uruchom jako: bash scripts/03_verify.sh
# =============================================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log()  { echo -e "${GREEN}[OK]${NC} $1"; }
warn() { echo -e "${YELLOW}[!!]${NC} $1"; }
info() { echo -e "${BLUE}[..]${NC} $1"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$SCRIPT_DIR/docker/.env"

set -a; source "$ENV_FILE" 2>/dev/null; set +a
IP="${PI_IP:-$(hostname -I | awk '{print $1}')}"

PASS=0; FAIL=0; WARN=0

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║      pi-kit — weryfikacja usług          ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ---------------------------------------------------------------------------
#  Funkcja sprawdzania HTTP
# ---------------------------------------------------------------------------
check_http() {
    local name=$1 url=$2 expected_code=${3:-200}
    local code
    code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$url" 2>/dev/null || echo "000")

    if [[ "$code" == "$expected_code" ]] || [[ "$code" == "200" ]] || [[ "$code" == "302" ]] || [[ "$code" == "301" ]]; then
        log "$(printf '%-28s' "$name") → HTTP $code ✓"
        PASS=$((PASS+1))
    elif [[ "$code" == "000" ]]; then
        warn "$(printf '%-28s' "$name") → Brak odpowiedzi (timeout/błąd)"
        FAIL=$((FAIL+1))
    else
        warn "$(printf '%-28s' "$name") → HTTP $code (oczekiwano $expected_code)"
        WARN=$((WARN+1))
    fi
}

# ---------------------------------------------------------------------------
#  Sprawdź kontenery Docker
# ---------------------------------------------------------------------------
info "Status kontenerów:"
echo ""

CONTAINERS=(pihole cloudflare-ddns nginx-proxy-manager portainer homarr filebrowser nextcloud-db nextcloud vaultwarden homeassistant prometheus node-exporter grafana)

for container in "${CONTAINERS[@]}"; do
    STATUS=$(docker inspect --format='{{.State.Status}}' "$container" 2>/dev/null || echo "nieznany")
    HEALTH=$(docker inspect --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}brak{{end}}' "$container" 2>/dev/null || echo "")

    if [[ "$STATUS" == "running" ]]; then
        if [[ "$HEALTH" == "unhealthy" ]]; then
            warn "$(printf '%-28s' "$container") → running ⚠ (unhealthy)"
            WARN=$((WARN+1))
        else
            log "$(printf '%-28s' "$container") → $STATUS"
            PASS=$((PASS+1))
        fi
    else
        warn "$(printf '%-28s' "$container") → $STATUS"
        FAIL=$((FAIL+1))
    fi
done

echo ""
info "Odpowiedzi HTTP:"
echo ""

check_http "Homarr"              "http://${IP}:7575"
check_http "Portainer"           "http://${IP}:9000"
check_http "Pi-Hole admin"       "http://${IP}:8053/admin"
check_http "NGINX Proxy Manager" "http://${IP}:81"
check_http "Nextcloud"           "http://${IP}:8083"
check_http "Vaultwarden"         "http://${IP}:8082"
check_http "Home Assistant"      "http://${IP}:8123"
check_http "Grafana"             "http://${IP}:3000"
check_http "File Browser"        "http://${IP}:8085"
check_http "Prometheus"          "http://${IP}:9090/-/healthy"

# ---------------------------------------------------------------------------
#  RAM i CPU
# ---------------------------------------------------------------------------
echo ""
info "Zużycie zasobów:"
echo ""
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}" 2>/dev/null | head -20

echo ""
info "Pamięć systemowa:"
free -h | grep -E "Mem|Swap"

# ---------------------------------------------------------------------------
#  Podsumowanie
# ---------------------------------------------------------------------------
echo ""
echo "╔══════════════════════════════════════════╗"
printf  "║  ✓ OK: %-5s  ⚠ Uwagi: %-5s  ✗ Błędy: %-5s║\n" "$PASS" "$WARN" "$FAIL"
echo "╚══════════════════════════════════════════╝"
echo ""

if [[ $FAIL -gt 0 ]]; then
    warn "Sprawdź logi niedziałających serwisów:"
    echo "   docker logs <nazwa_kontenera>"
    echo "   np: docker logs nextcloud"
fi

if [[ $FAIL -eq 0 && $WARN -eq 0 ]]; then
    log "Wszystko działa poprawnie!"
    echo ""
    info "Przeczytaj docs/INSTRUKCJA_SERWISOW.md żeby skonfigurować każdą usługę."
fi
echo ""
