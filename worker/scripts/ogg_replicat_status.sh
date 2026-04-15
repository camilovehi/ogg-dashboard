#!/bin/bash

# Validar si se proporcionó el host
if [ -z "$1" ]; then
  echo "Uso: $0 <host|ip> [filtro]"
  exit 1
fi

HOST="$1"
FILTER="$2"

URL="http://$HOST/services/v2/replicats"
TIMEZONE="America/Lima"

# Definir funciones de formato
format_time() {
  local total_seconds=$1
  if [[ "$total_seconds" == "N/A" ]]; then
    echo "N/A"
    return
  fi
  local days=$((total_seconds / 86400))
  local hours=$(( (total_seconds % 86400) / 3600 ))
  local minutes=$(( (total_seconds % 3600) / 60 ))
  local seconds=$(( total_seconds % 60 ))
  printf "%dd %02d:%02d:%02d\n" $days $hours $minutes $seconds
}

# Obtener lista de replicats
replicats=$(curl -s --insecure -u "$OGG_USER:$OGG_PASS" "$URL" | jq -r '.response.items[] | .name')

# Si se pasa filtro, aplicarlo
if [ -n "$FILTER" ]; then
  # Convertir filtro con wildcard * a expresión regex compatible con grep -E
  regex_filter="^${FILTER//\*/.*}$"

  replicats=$(echo "$replicats" | grep -iE "$regex_filter")
  
  if [ -z "$replicats" ]; then
    echo "No matching extracts found for filter: '$FILTER'"
    exit 0
  fi
fi

# Encabezado
header=$(printf "%-10s %-10s %-12s %-16s %-18s %-25s %-40s %-7s %-8s %-10s\n" \
"PROCESS" "STATUS" "PID" "LAG" "SinceLagReported" "LAST" "PATH" "TRA_PRE" "SEQUENCE" "OFSET")

# Inicializar array
output_lines=()

for rep in $replicats; do
  info=$(curl -s --insecure -u "$OGG_USER:$OGG_PASS" "$URL/$rep/info/status")

  status=$(echo "$info" | jq -r '.response.status')
  pid=$(echo "$info" | jq -r '.response.processId')
  lag=$(echo "$info" | jq -r '.response.lag // "N/A"')
  lag_format=$(format_time "$lag")
  sinceLagReported=$(echo "$info" | jq -r '.response.sinceLagReported // "N/A"')
  sinceLagReported_formt=$(format_time "$sinceLagReported")
  last=$(echo "$info" | jq -r '.response.lastStarted // "-"')
  path=$(echo "$info" | jq -r '.response.position.path // "N/A"')
  name=$(echo "$info" | jq -r '.response.position.name // "N/A"')
  seq=$(echo "$info" | jq -r '.response.position.sequence // "N/A"')
  offset=$(echo "$info" | jq -r '.response.position.offset // "-"')
  formatted_date=$(TZ="$TIMEZONE" date -d "$last" +"%Y-%m-%d %H:%M:%S")

  line=$(printf "%-10s %-10s %-12s %-16s %-18s %-25s %-40s %-7s %-8s %-10s\n" \
"$rep" "$status" "$pid" "$lag_format" "$sinceLagReported_formt" "$formatted_date" "$path" "$name" "$seq" "$offset")

  output_lines+=("$rep|$line")
done

# Imprimir encabezado
echo -e "$header"

# Ordenar e imprimir
for entry in "${output_lines[@]}"; do
  echo "$entry"
done | sort -t'|' -k1,1 | cut -d'|' -f2-

