# 🍓 pi-kit

**Gotowy homelab na Raspberry Pi 4 (8 GB RAM)**  
Spersonalizowany zestaw usług wybranych na podstawie Twoich potrzeb.

\---

## 📋 Spis treści

* [Twój zestaw usług](#-twój-zestaw-usług)
* [Zużycie RAM](#-zużycie-ram)
* [Wymagania](#-wymagania)
* [Szybki start](#-szybki-start)
* [Struktura projektu](#-struktura-projektu)
* [Adresy usług](#-adresy-usług)
* [Opcjonalne usługi](#-opcjonalne-usługi)
* [Backup](#-backup)
* [Rozwiązywanie problemów](#-rozwiązywanie-problemów)

\---

## ✅ Twój zestaw usług

Usługi dobrane na podstawie Twoich odpowiedzi. Podzielone na 5 warstw wdrożenia.

### Zalecane (11 usług)

|Warstwa|Usługa|Opis|Port|
|-|-|-|-|
|🌐 Sieć|**Pi-Hole**|Blokowanie reklam DNS dla całej sieci|8053|
|🌐 Sieć|**Cloudflare DDNS**|Automatyczna aktualizacja IP w domenie|—|
|🌐 Sieć|**NGINX Proxy Manager**|Reverse proxy + certyfikaty SSL|80/443/81|
|🖥️ Zarządzanie|**Portainer**|Zarządzanie kontenerami Docker przez GUI|9000|
|🖥️ Zarządzanie|**Homarr**|Dashboard startowy z linkami do usług|7575|
|🖥️ Zarządzanie|**Cockpit**|Panel zarządzania systemem + terminal web|9090\*|
|📁 Pliki|**File Browser**|Przeglądarka plików przez przeglądarkę|8085|
|☁️ Dane|**Nextcloud**|Własna chmura (zamiennik Google Drive)|8083|
|🔑 Dane|**Vaultwarden**|Menedżer haseł (zamiennik Bitwarden Cloud)|8082|
|🏠 Smart|**Home Assistant**|Centrum smart home i automatyzacje|8123|
|📊 Monitoring|**Prometheus + Grafana**|Metryki systemu i wykresy|3000/9090|

> \*Cockpit instalowany jest jako pakiet systemowy, nie przez Docker. Patrz sekcja \[Cockpit](#cockpit).

### Opcjonalne (2 usługi)

|Usługa|Opis|Jak włączyć|
|-|-|-|
|**Twingate**|Bezpieczny zdalny dostęp bez otwierania portów|Odkomentuj w `docker-compose.yml`|
|**Fail2Ban**|Ochrona przed atakami brute-force|Odkomentuj w `docker-compose.yml`|

### Niepotrzebne (odrzucone)

Na podstawie Twoich odpowiedzi pominięto: Jellyfin, Plex, Tautulli, Radarr, Sonarr, Lidarr, Bazarr, Prowlarr, Overseerr, qBittorrent, NZBGet, Immich, Docmost, Hoarder, Frigate, Zigbee2MQTT, Octoprint, InfluxDB2, TeslaMate, Glance.

\---

## 💾 Zużycie RAM

Raspberry Pi 4 ma **8 192 MB RAM**. Poniżej szacunkowe zużycie każdej usługi.

|Usługa|Idle (MB)|Praca (MB)|Max (MB)|Uwagi|
|-|:-:|:-:|:-:|-|
|**System (OS + kernel)**|350|400|500|Raspberry Pi OS / Ubuntu|
|**Docker daemon**|80|100|150|Silnik kontenerów|
|Pi-Hole|50|80|120|Lekki, tylko DNS|
|Cloudflare DDNS|15|20|30|Minimalny|
|NGINX Proxy Manager|40|60|100|Lekki reverse proxy|
|Portainer|70|90|150|GUI dla Dockera|
|Homarr|70|90|150|Dashboard|
|File Browser|20|40|80|Bardzo lekki|
|Nextcloud DB (MariaDB)|150|250|400|Baza danych|
|**Nextcloud**|200|400|800|Największy pożeracz|
|Vaultwarden|50|70|120|Bardzo wydajny|
|Home Assistant|250|400|700|Zależy od integracji|
|Prometheus|60|100|200|Zależy od retencji|
|Node Exporter|15|20|40|Minimalne|
|Grafana|80|130|250|Zależy od dashboardów|
|**SUMA (typowa praca)**|**\~1 500**|**\~2 250**|**\~3 790**||
|**Wolne RAM (typowa praca)**|**\~6 700**|**\~5 950**|**\~4 400**|z 8 192 MB|

> 📊 \*\*Szacunki dla ARM64 (Pi 4).\*\* Rzeczywiste wartości zależą od liczby użytkowników,
> rozmiaru biblioteki Nextcloud i liczby automatyzacji w Home Assistant.
>
> ✅ \*\*Wniosek:\*\* 8 GB spokojnie wystarcza na cały stack z dużym zapasem.

### Monitoring RAM w czasie rzeczywistym

```bash
# Szybki podgląd wszystkich kontenerów
bash scripts/manage.sh status

# Albo bezpośrednio Docker stats
docker stats --no-stream
```

\---

## 🔧 Wymagania

### Sprzęt

* Raspberry Pi 4 **8 GB RAM** ✅
* Karta microSD **min. 64 GB** klasy A2 (lub SSD przez USB 3.0 — zalecane)
* Stałe zasilanie (oficjalny zasilacz 5V 3A)
* Połączenie ethernet (preferowane) lub WiFi

### System

* Raspberry Pi OS Lite **64-bit** lub Ubuntu Server 22.04/24.04 arm64
* Dostęp SSH

### Konto zewnętrzne (opcjonalnie, ale potrzebne do DDNS)

* Konto Cloudflare + własna domena dla NGINX Proxy Manager i DDNS

\---

## 🚀 Szybki start

Szczegółowe komendy znajdziesz w pliku `KOMENDY.txt`.

```bash
# 1. Instalacja systemu i Docker
sudo bash scripts/00\_install.sh

# 2. Wyloguj się i zaloguj ponownie (ważne!)
exit

# 3. Wypełnij hasła w pliku .env
nano docker/.env

# 4. Automatyczna konfiguracja
bash scripts/01\_configure.sh

# 5. Uruchom wszystkie usługi
bash scripts/02\_start.sh

# 6. Sprawdź czy wszystko działa
bash scripts/03\_verify.sh
```

Po uruchomieniu otwórz dashboard: **http://TWOJE\_IP:7575**

\---

## 📁 Struktura projektu

```
pi-kit/
├── KOMENDY.txt                    ← zacznij tutaj — wszystkie komendy po kolei
├── README.md                      ← ten plik
│
├── docker/
│   ├── docker-compose.yml         ← cały stack (zalecane + opcjonalne)
│   ├── .env                       ← ⚠️  wpisz tu swoje hasła (nigdy nie commituj!)
│   ├── cloudflare-ddns/
│   │   └── config.json            ← generowany przez 01\_configure.sh
│   ├── filebrowser/
│   │   └── settings.json          ← konfiguracja File Browser
│   ├── grafana/
│   │   └── provisioning/          ← auto-konfiguracja datasource Prometheus
│   ├── homarr/
│   │   └── configs/default.json   ← gotowy dashboard z linkami
│   └── prometheus/
│       └── prometheus.yml         ← konfiguracja zbierania metryk
│
├── scripts/
│   ├── 00\_install.sh              ← Docker + firewall + optymalizacja systemu
│   ├── 01\_configure.sh            ← auto-wykrywa IP, generuje pliki konfiguracyjne
│   ├── 02\_start.sh                ← pobiera obrazy i uruchamia kontenery
│   ├── 03\_verify.sh               ← sprawdza czy wszystkie usługi żyją
│   └── manage.sh                  ← codzienna obsługa (start/stop/backup/update)
│
├── backups/                       ← katalog backupów (tworzony automatycznie)
│
└── docs/
    └── INSTRUKCJA\_SERWISOW.md     ← co zrobić po pierwszym starcie każdego serwisu
```

\---

## 🌐 Adresy usług

Zastąp `TWOJE\_IP` lokalnym adresem Pi (sprawdź: `hostname -I`).

|Usługa|Adres lokalny|Domyślne dane|
|-|-|-|
|**Homarr** (zacznij tutaj)|`http://TWOJE\_IP:7575`|brak — skonfiguruj przy starcie|
|**Portainer**|`http://TWOJE\_IP:9000`|stwórz przy pierwszym wejściu|
|**Pi-Hole**|`http://TWOJE\_IP:8053/admin`|hasło z `.env`|
|**NGINX Proxy Manager**|`http://TWOJE\_IP:81`|admin@example.com / changeme|
|**Nextcloud**|`http://TWOJE\_IP:8083`|dane z `.env`|
|**Vaultwarden**|`http://TWOJE\_IP:8082`|stwórz konto|
|**Home Assistant**|`http://TWOJE\_IP:8123`|kreator przy starcie|
|**Grafana**|`http://TWOJE\_IP:3000`|dane z `.env`|
|**File Browser**|`http://TWOJE\_IP:8085`|admin / admin|
|**Prometheus**|`http://TWOJE\_IP:9090`|brak logowania|

> ⚠️ \*\*Bezpieczeństwo:\*\* Zmień domyślne hasła przy pierwszym logowaniu do każdej usługi!

\---

## 🔒 Opcjonalne usługi

### Włączanie Twingate lub Fail2Ban

1. Otwórz `docker/docker-compose.yml`
2. Znajdź sekcję `# OPCJONALNE` na końcu pliku
3. Odkomentuj żądaną usługę (usuń `#` z każdej linii)
4. Dodaj wymagane dane do `docker/.env`
5. Uruchom: `bash scripts/manage.sh start`

### Cockpit (panel systemu)

Cockpit działa najlepiej zainstalowany bezpośrednio na systemie (nie przez Docker):

```bash
# Instalacja
sudo apt install cockpit -y
sudo systemctl enable --now cockpit.socket

# Dostęp
# http://TWOJE\_IP:9090
# Login: użytkownik systemowy Pi (pi lub ubuntu)
```

Cockpit daje dostęp do: terminala webowego, logów systemowych, zarządzania dyskami, monitoringu CPU/RAM/sieci — wszystko przez przeglądarkę bez SSH.

\---

## 💾 Backup

### Ręczny backup

```bash
bash scripts/manage.sh backup
```

Tworzy skompresowane archiwa wolumenów Docker w katalogu `backups/DATA\_GODZINA/`.

### Automatyczny backup (co tydzień)

```bash
crontab -e
# Dodaj (backup każda niedziela o 3:00):
0 3 \* \* 0 /home/pi/pi-kit/scripts/manage.sh backup >> /home/pi/pi-kit/backups/cron.log 2>\&1
```

### Co jest backupowane

|Plik|Zawartość|
|-|-|
|`vaultwarden.tar.gz`|**Wszystkie hasła** — najważniejszy!|
|`nextcloud.tar.gz`|Pliki i dane Nextcloud|
|`nextcloud-db.tar.gz`|Baza danych Nextcloud|
|`homeassistant.tar.gz`|Konfiguracja i automatyzacje HA|
|`pihole.tar.gz`|Listy blokad i ustawienia DNS|
|`grafana.tar.gz`|Dashboardy i konfiguracja|
|`prometheus.tar.gz`|Dane historyczne metryk|

### Przywrócenie backupu

```bash
bash scripts/manage.sh restore backups/20240101\_030000
```

\---

## 🔧 Rozwiązywanie problemów

### Kontener nie startuje

```bash
docker logs NAZWA\_KONTENERA
# np:
docker logs nextcloud
docker logs homeassistant
```

### Brak pamięci

```bash
free -h
docker stats --no-stream
# Zatrzymaj niepotrzebne kontenery:
docker stop NAZWA
```

### Nextcloud błąd "trusted domain"

Dodaj do `docker/.env`:

```
NEXTCLOUD\_TRUSTED\_DOMAINS=192.168.1.100 nextcloud.twoja-domena.pl
```

Następnie: `bash scripts/manage.sh restart nextcloud`

### Pi-Hole nie blokuje reklam

Sprawdź czy router używa Pi jako DNS:

```bash
# Na komputerze w sieci:
nslookup ads.google.com TWOJE\_IP
# Powinno zwrócić: 0.0.0.0
```

### Home Assistant nie wykrywa urządzeń

* Upewnij się że kontener działa z `network\_mode: host`
* Sprawdź logi: `docker logs homeassistant`
* Wejdź w **Settings → Devices** i kliknij **Reload**

### Resetowanie hasła do usługi

```bash
# Vaultwarden — przez panel admina:
# http://TWOJE\_IP:8082/admin → Users → Reset password

# Pi-Hole:
docker exec pihole pihole -a -p NOWE\_HASLO

# Grafana:
docker exec grafana grafana-cli admin reset-admin-password NOWE\_HASLO

# File Browser:
docker exec -it filebrowser filebrowser users update admin --password NOWE\_HASLO
```

\---

## 📝 Aktualizacje

```bash
# Aktualizuj wszystkie usługi do najnowszych obrazów:
bash scripts/manage.sh update

# Zalecane: wykonaj backup przed aktualizacją
bash scripts/manage.sh backup
bash scripts/manage.sh update
```

\---

## 🛡️ Bezpieczeństwo — checklista

* \[ ] Zmienione wszystkie hasła w `docker/.env`
* \[ ] Zmienione domyślne hasło w NGINX Proxy Manager (`changeme`)
* \[ ] Zmienione domyślne hasło w File Browser (`admin`)
* \[ ] Vaultwarden dostępny tylko przez HTTPS (przez NPM)
* \[ ] Nextcloud dostępny tylko przez HTTPS (przez NPM)
* \[ ] Firewall UFW aktywny (`sudo ufw status`)
* \[ ] Regularne backupy skonfigurowane (cron)
* \[ ] `docker/.env` NIE jest w publicznym repozytorium git

```bash
# Dodaj do .gitignore jeśli używasz git:
echo "docker/.env" >> .gitignore
echo "backups/" >> .gitignore
echo "docker/cloudflare-ddns/config.json" >> .gitignore
```

\---

*Projekt wygenerowany przez pi-kit na podstawie Twoich preferencji.*  
*Raspberry Pi 4 · 8 GB RAM · Docker · 11 zalecanych usług*

