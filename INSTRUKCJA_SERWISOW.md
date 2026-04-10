# Instrukcja konfiguracji serwisów — pierwsze uruchomienie

Po uruchomieniu `02_start.sh` każda usługa wymaga krótkiej konfiguracji.
Wykonuj po kolei — warstwa po warstwie.

---

## Warstwa 1 — Fundament sieci

### Pi-Hole
**Adres:** `http://TWOJE_IP:8053/admin`  
**Hasło:** z `docker/.env` → `PIHOLE_WEB_PASSWORD`

1. Zaloguj się do panelu administracyjnego
2. Wejdź w **Settings → DNS** i ustaw upstream DNS np. `1.1.1.1` i `8.8.8.8`
3. Wejdź w **Settings → DHCP** — **nie włączaj** DHCP serwera w Pi-Hole (zostaw w routerze)
4. W routerze domowym zmień serwer DNS na IP swojego Raspberry Pi
5. Po zmianie DNS — wszystkie urządzenia w sieci będą miały blokowane reklamy
6. Lista blokowana jest aktualizowana automatycznie co tydzień

> 💡 Sprawdź działanie: wejdź na `ads.google.com` — powinna pokazać się pusta strona

---

### Cloudflare DDNS
**Brak panelu — działa automatycznie w tle**

1. Sprawdź czy kontener działa: `docker logs cloudflare-ddns`
2. Powinieneś zobaczyć komunikat o aktualizacji rekordu DNS
3. Aktualizacja następuje co 5 minut

> ⚠️ Wymaga uzupełnienia `CF_API_TOKEN`, `CF_ZONE_ID`, `CF_RECORD_NAME` w `.env`

---

### NGINX Proxy Manager
**Adres:** `http://TWOJE_IP:81`  
**Domyślny email:** `admin@example.com`  
**Domyślne hasło:** `changeme`

1. Zaloguj się (powyższe dane)
2. **Natychmiast zmień hasło** w prawym górnym rogu → Account
3. Dodaj Proxy Host dla każdej usługi którą chcesz dostępną z zewnątrz:
   - Domain Names: `nextcloud.twoja-domena.pl`
   - Forward Hostname: `nextcloud` (nazwa kontenera)
   - Forward Port: `80`
   - Włącz: **Block Common Exploits**, **Websockets Support**
   - Zakładka SSL: **Request a new SSL Certificate** → Let's Encrypt → Force SSL

> 💡 Zacznij od wystawienia tylko Nextcloud i Vaultwarden — resztę trzymaj lokalnie

---

## Warstwa 2 — Zarządzanie serwerem

### Portainer
**Adres:** `http://TWOJE_IP:9000`

1. Przy pierwszym wejściu stwórz konto administratora
2. Wybierz **Get Started** → **local** środowisko
3. Możesz teraz zarządzać wszystkimi kontenerami przez GUI
4. Zakładka **Stacks** → możesz edytować docker-compose.yml przez interfejs
5. Zakładka **Containers** → podgląd logów, restart, terminal w kontenerze

---

### Homarr (Dashboard)
**Adres:** `http://TWOJE_IP:7575`

1. Gotowa konfiguracja z linkami do wszystkich usług jest już załadowana
2. Kliknij ikonę edycji (ołówek) żeby personalizować układ
3. Dodaj widgety: kliknij **+** w trybie edycji → **Widgets**
4. Przydatne widgety: **System Stats**, **Docker**, **Date & Time**
5. Możesz dodać integrację z Portainerem żeby widzieć status kontenerów

---

### File Browser
**Adres:** `http://TWOJE_IP:8085`  
**Login:** `admin`  
**Hasło:** `admin` ← **zmień natychmiast!**

1. Zaloguj się
2. Kliknij w ikonę użytkownika (prawy górny róg) → **Settings** → zmień hasło
3. Masz dostęp do całego katalogu domowego użytkownika Pi
4. Możesz tworzyć użytkowników z ograniczonym dostępem: **Settings → User Management**

---

## Warstwa 3 — Twoje dane

### Nextcloud
**Adres:** `http://TWOJE_IP:8083`  
**Login/Hasło:** z `docker/.env` → `NEXTCLOUD_ADMIN_USER` / `NEXTCLOUD_ADMIN_PASSWORD`

1. Pierwsze uruchomienie może potrwać 2-3 minuty
2. Zaloguj się danymi z `.env`
3. Zainstaluj aplikacje (prawy górny róg → Apps):
   - **Nextcloud Notes** — notatki (zastępuje Docmost)
   - **Calendar** — kalendarz
   - **Contacts** — kontakty
   - **Talk** — komunikator
4. Zainstaluj klienta na komputerze: [nextcloud.com/install](https://nextcloud.com/install)
5. Zainstaluj klienta na telefonie: Nextcloud z Google Play / App Store
6. Włącz HTTPS przez NGINX Proxy Manager zanim zainstaluj na telefonie

> ⚠️ Przy pierwszym uruchomieniu dodaj `NEXTCLOUD_TRUSTED_DOMAINS` w `.env` jeśli dostęp przez domenę nie działa

---

### Vaultwarden
**Adres:** `http://TWOJE_IP:8082`  
**Panel admina:** `http://TWOJE_IP:8082/admin` (token z `.env`)

1. Utwórz konto przez przycisk **Create account**
2. Zainstaluj rozszerzenie **Bitwarden** w przeglądarce
3. W rozszerzeniu zmień serwer: kliknij ikonę ⚙️ → **Server URL** → `http://TWOJE_IP:8082`
4. Zaloguj się danymi które właśnie stworzyłeś
5. **Eksportuj hasła z poprzedniego menedżera** i zaimportuj do Vaultwarden:
   - Zaloguj się przez przeglądarkę → **Tools → Import Data**
   - Obsługuje: Bitwarden JSON, LastPass CSV, 1Password, i inne

> ⚠️ Koniecznie skonfiguruj HTTPS przez NGINX zanim zaczniesz używać poza siecią lokalną!  
> 💡 Backup: `bash scripts/manage.sh backup` — plik `vaultwarden.tar.gz` zawiera wszystkie hasła

---

## Warstwa 4 — Smart home

### Home Assistant
**Adres:** `http://TWOJE_IP:8123`

1. Przy pierwszym wejściu przejdź przez kreator konfiguracji
2. Podaj imię, lokalizację (ważne dla automatyzacji opartych na wschodzie/zachodzie słońca)
3. HA automatycznie wykryje urządzenia w Twojej sieci
4. Dodaj integracje: **Settings → Devices & Services → + Add Integration**
5. Zainstaluj aplikację mobilną: **Home Assistant** z Google Play / App Store
6. W aplikacji: **Settings → Companion App → Add Server** → `http://TWOJE_IP:8123`

**Przydatne integracje:**
- **Pi-hole** — sterowanie blokadą DNS z HA
- **HACS** — nieoficjalne dodatki (zainstaluj ze strony hacs.xyz)
- **Mobile App** — powiadomienia push na telefon

**Przykładowa automatyzacja (powiadomienie):**
- Settings → Automations → + Create Automation
- Trigger: Device → Twoje urządzenie → stan zmienia się
- Action: Call service → notify.mobile_app_TWÓJ_TELEFON

---

## Warstwa 5 — Monitoring

### Grafana
**Adres:** `http://TWOJE_IP:3000`  
**Login/Hasło:** z `docker/.env` → `GRAFANA_ADMIN_USER` / `GRAFANA_ADMIN_PASSWORD`

1. Źródło danych Prometheus jest już skonfigurowane automatycznie
2. Importuj gotowy dashboard dla Raspberry Pi:
   - Kliknij **+** → **Import dashboard**
   - Wpisz ID: **11074** (Node Exporter Full) → **Load**
   - Wybierz źródło danych: **Prometheus** → **Import**
3. Masz teraz pełny dashboard z CPU, RAM, temperaturą, siecią i dyskiem

**Konfiguracja alertów:**
- Dashboard → Panel → Edit → Alert → + New alert rule
- Przykład: alert gdy RAM > 85%:
  - Query: `(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 85`
- Contact point: **Alerting → Contact points → + Add** → Email lub Telegram

---

### Prometheus
**Adres:** `http://TWOJE_IP:9090`  
**Brak logowania — tylko sieć lokalna**

Prometheus działa automatycznie. Możesz sprawdzić status:
1. Wejdź na `http://TWOJE_IP:9090/targets`
2. Powinieneś widzieć `raspberry-pi` ze statusem **UP**
3. Dane zbierane są co 15 sekund i przechowywane przez 30 dni

---

## Opcjonalne usługi

### Twingate (zdalny dostęp)
1. Zarejestruj się na [twingate.com](https://twingate.com) (darmowy plan: do 5 urządzeń)
2. Stwórz sieć i wygeneruj tokeny dla kontenera
3. Odkomentuj sekcję `twingate` w `docker/docker-compose.yml`
4. Dodaj tokeny do `docker/.env`
5. Uruchom: `bash scripts/manage.sh start`
6. Zainstaluj klienta Twingate na telefonie/laptopie
7. Możesz teraz dostać się do wszystkich usług z dowolnego miejsca bez otwierania portów

### Fail2Ban (ochrona)
1. Odkomentuj sekcję `fail2ban` w `docker/docker-compose.yml`
2. Uruchom: `bash scripts/manage.sh start`
3. Fail2Ban automatycznie blokuje IP po 5 nieudanych próbach logowania
4. Sprawdź zbanowane IP: `docker exec fail2ban fail2ban-client status`

---

## Backup — ważne!

Wykonuj backup przynajmniej raz w tygodniu:

```bash
bash scripts/manage.sh backup
```

Backup zapisuje się w katalogu `backups/DATA_GODZINA/`.  
Przenieś go na zewnętrzny dysk lub do chmury!

**Automatyczny backup (cron):**
```bash
crontab -e
# Dodaj linię (backup co niedzielę o 3:00):
0 3 * * 0 /home/pi/pi-kit/scripts/manage.sh backup >> /home/pi/pi-kit/backups/cron.log 2>&1
```
