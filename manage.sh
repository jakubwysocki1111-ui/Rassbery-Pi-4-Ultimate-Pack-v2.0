#!/bin/bash
# =============================================================================
#  manage.sh — codzienna obsługa pi-kit
#  Użycie: bash scripts/manage.sh [komenda]
#
#  Komendy:
#    start      — uruchom wszystkie kontenery
#    stop       — zatrzymaj wszystkie kontenery
#    restart    — restart wszystkich kontenerów
#    update     — pobierz nowe obrazy i zrestartuj
#    backup     — wykonaj backup danych
#    logs       — pokaż logi (opcjonalnie: logs <nazwa>)
#    status     — pokaż status
#    prune      — wyczyść nieużywane obrazy/kontenery
# =============================================================================

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
log()  { echo -e "${GREEN}[OK]${NC} $1"; }
warn() { echo -e "${YELLOW}[!!]${NC} $1"; }
info() { echo -e "${BLUE}[..]${NC} $1"; }
fail() { echo -e "${RED}[ERR]${NC} $1"; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
COMPOSE_DIR="$SCRIPT_DIR/docker"
BACKUP_DIR="$SCRIPT_DIR/backups"

cd "$COMPOSE_DIR" || fail "Nie można wejść do katalogu docker/"

usage() {
    echo ""
    echo "Użycie: bash scripts/manage.sh [komenda]"
    echo ""
    echo "  start              Uruchom wszystkie kontenery"
    echo "  stop               Zatrzymaj wszystkie kontenery"
    echo "  restart [nazwa]    Restart wszystkich lub jednego kontenera"
    echo "  update             Aktualizuj obrazy i zrestartuj"
    echo "  backup             Wykonaj backup wolumenów"
    echo "  restore [plik]     Przywróć backup"
    echo "  logs [nazwa]       Pokaż logi (wszystkie lub jednego)"
    echo "  status             Pokaż status kontenerów i RAM"
    echo "  prune              Wyczyść nieużywane obrazy"
    echo ""
}

case "${1:-help}" in

    start)
        info "Uruchamianie kontenerów..."
        docker compose up -d --remove-orphans
        log "Kontenery uruchomione"
        ;;

    stop)
        warn "Zatrzymywanie wszystkich kontenerów..."
        docker compose down
        log "Kontenery zatrzymane"
        ;;

    restart)
        if [[ -n "$2" ]]; then
            info "Restart kontenera: $2"
            docker compose restart "$2"
            log "Kontener $2 zrestartowany"
        else
            info "Restart wszystkich kontenerów..."
            docker compose restart
            log "Wszystkie kontenery zrestartowane"
        fi
        ;;

    update)
        info "Pobieranie nowych obrazów..."
        docker compose pull
        info "Zatrzymywanie starych kontenerów..."
        docker compose down
        info "Uruchamianie nowych kontenerów..."
        docker compose up -d --remove-orphans
        log "Aktualizacja zakończona"
        info "Stare obrazy możesz usunąć: bash scripts/manage.sh prune"
        ;;

    backup)
        TIMESTAMP=$(date +%Y%m%d_%H%M%S)
        BACKUP_PATH="$BACKUP_DIR/$TIMESTAMP"
        mkdir -p "$BACKUP_PATH"
        info "Backup danych do: $BACKUP_PATH"

        # Lista wolumenów do backupu
        VOLUMES=(
            "vaultwarden_data:vaultwarden"
            "nextcloud_data:nextcloud"
            "nextcloud_db:nextcloud-db"
            "homeassistant_config:homeassistant"
            "pihole_data:pihole"
            "grafana_data:grafana"
            "prometheus_data:prometheus"
        )

        for vol_entry in "${VOLUMES[@]}"; do
            vol="${vol_entry%%:*}"
            name="${vol_entry##*:}"

            # Sprawdź czy wolumin istnieje
            if docker volume inspect "$vol" &>/dev/null; then
                info "Backup: $vol..."
                docker run --rm \
                    -v "${vol}:/source:ro" \
                    -v "${BACKUP_PATH}:/backup" \
                    alpine tar czf "/backup/${name}.tar.gz" -C /source . 2>/dev/null
                SIZE=$(du -sh "${BACKUP_PATH}/${name}.tar.gz" 2>/dev/null | cut -f1)
                log "  $name.tar.gz ($SIZE)"
            else
                warn "  Wolumin $vol nie istnieje — pomijam"
            fi
        done

        TOTAL_SIZE=$(du -sh "$BACKUP_PATH" | cut -f1)
        log "Backup zakończony: $BACKUP_PATH ($TOTAL_SIZE)"
        echo ""
        info "Przenieś backup na zewnętrzny dysk lub do chmury!"
        ;;

    restore)
        [[ -z "$2" ]] && fail "Podaj plik backupu: bash scripts/manage.sh restore backups/20240101_120000"
        RESTORE_PATH="$2"
        [[ ! -d "$RESTORE_PATH" ]] && fail "Katalog backupu nie istnieje: $RESTORE_PATH"

        warn "UWAGA: Przywrócenie backupu nadpisze obecne dane!"
        read -p "Czy kontynuować? [t/N]: " confirm
        [[ "$confirm" != "t" && "$confirm" != "T" ]] && { info "Anulowano."; exit 0; }

        info "Zatrzymywanie kontenerów..."
        docker compose down

        for backup_file in "$RESTORE_PATH"/*.tar.gz; do
            name=$(basename "$backup_file" .tar.gz)
            vol="${name}_data"

            # Mapowanie nazw
            case "$name" in
                nextcloud-db) vol="nextcloud_db" ;;
                homeassistant) vol="homeassistant_config" ;;
                pihole) vol="pihole_data" ;;
                *) vol="${name}_data" ;;
            esac

            if docker volume inspect "$vol" &>/dev/null; then
                info "Przywracam: $name → $vol..."
                docker run --rm \
                    -v "${vol}:/target" \
                    -v "${RESTORE_PATH}:/backup:ro" \
                    alpine sh -c "rm -rf /target/* && tar xzf /backup/${name}.tar.gz -C /target"
                log "  $name przywrócony"
            fi
        done

        info "Uruchamianie kontenerów..."
        docker compose up -d
        log "Restore zakończony"
        ;;

    logs)
        if [[ -n "$2" ]]; then
            docker compose logs -f --tail=100 "$2"
        else
            docker compose logs -f --tail=50
        fi
        ;;

    status)
        echo ""
        info "Status kontenerów:"
        docker compose ps --format "table {{.Name}}\t{{.Status}}\t{{.Ports}}"
        echo ""
        info "Zużycie RAM i CPU:"
        docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}" 2>/dev/null
        echo ""
        info "Pamięć systemowa:"
        free -h | grep -E "Mem|Swap"
        echo ""
        info "Dysk:"
        df -h / | tail -1
        ;;

    prune)
        warn "Usuwanie nieużywanych obrazów i kontenerów..."
        docker system prune -f
        docker image prune -f
        log "Czyszczenie zakończone"
        docker system df
        ;;

    help|--help|-h|*)
        usage
        ;;
esac
