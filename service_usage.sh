#!/usr/bin/env bash
# Øvelse 3 – Del 2 (Bash / Linux)
# Krav:
# - systemctl til services
# - ps til CPU/memory
# - awk og almindelig Bash
# - Gem log i brugerens hjemmemappe

# 5. Logfil i hjemmemappen med tidsstempel
LOG="$HOME/service_usage_$(date +%Y%m%d_%H%M%S).log"

# Midlertidig fil til sortering
TMP="$(mktemp)"

# 1. Hent alle aktive (running) systemd-services
# --no-legend og --no-pager for ren output
systemctl list-units --type=service --state=running --no-legend --no-pager | while read -r line; do
    # 2. Servicenavn er første kolonne
    service_name=$(echo "$line" | awk '{print $1}')

    # Hent MainPID for servicen
    mainpid=$(systemctl show -p MainPID --value "$service_name")

    # Hvis MainPID = 0 → ingen tilknyttet proces
    if [[ "$mainpid" -eq 0 ]]; then
        continue
    fi

    # 3. Hent CPU- og memory-forbrug for processen via ps
    # %CPU og RSS (resident set size i KB)
    read -r pid cpu rss <<<"$(ps -p "$mainpid" -o pid=,pcpu=,rss= 2>/dev/null)"

    # Hvis processen ikke findes længere, skip
    if [[ -z "$pid" ]]; then
        continue
    fi

    # Konverter RSS til MB
    mem_mb=$(awk "BEGIN { printf \"%.2f\", $rss/1024 }")

    # Skriv til midlertidig fil: service pid cpu mem
    echo "$service_name $pid $cpu $mem_mb" >> "$TMP"
done

# 4. Sortér efter belastning (CPU, faldende) og
# 8. vis pæn tabel i konsollen
{
    printf "%-40s %-8s %-8s %-10s\n" "Service" "PID" "%CPU" "MemMB"
    printf "%-40s %-8s %-8s %-10s\n" "-------" "----" "----" "-----"

    # sortér på 3. kolonne (CPU) numerisk, faldende
    sort -k3 -nr "$TMP" | while read -r svc pid cpu mem; do
        printf "%-40s %-8s %-8.2f %-10.2f\n" "$svc" "$pid" "$cpu" "$mem"
    done
} | tee "$LOG"

# 5. Gem resultat i logfil (allerede gjort via tee)
echo "Resultat gemt i: $LOG"

# Ryd op
rm -f "$TMP"
