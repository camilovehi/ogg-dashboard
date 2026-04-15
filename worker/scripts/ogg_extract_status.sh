#!/bin/bash

# Validar si se proporcionó el host
if [ -z "$1" ]; then
  echo "Uso: $0 <host|ip> [filtro]"
  exit 1
fi

HOST="$1"
FILTER="$2"

URL="http://$HOST/services/v2/extracts"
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

# Obtener todos los extracts
extracts=$(curl -s --insecure -u "$OGG_USER:$OGG_PASS" "$URL" | jq -r '.response.items[] | .name')

# Si se pasa un filtro, aplicarlo (búsqueda insensible a mayúsculas y literal)
if [ -n "$FILTER" ]; then
  # Convertir filtro con wildcard * a expresión regex compatible con grep -E
  regex_filter="^${FILTER//\*/.*}$"

  extracts=$(echo "$extracts" | grep -iE "$regex_filter")

  if [ -z "$extracts" ]; then
    echo "No matching extracts found for filter: $FILTER"
    exit 0
  fi
fi



# Encabezado
header=$(printf "%-10s %-10s %-12s %-16s %-18s %-25s %-40s %-7s %-8s %-10s %-10s \n" "PROCESS" "STATUS" "PID" "LAG" "SinceLagReported" "LAST" "PATH" "TRA_PRE" "SEQUENCE" "OFSET" "CSN")

# Inicializar array para las líneas
output_lines=()

# Recorrer cada extract
for ext in $extracts; do
  info=$(curl -s --insecure -u "$OGG_USER:$OGG_PASS" "$URL/$ext/info/status")
  checkpoint=$(curl -s --insecure -u "$OGG_USER:$OGG_PASS" "$URL/$ext/info/checkpoints")

  status=$(echo "$info" | jq -r '.response.status')
  pid=$(echo "$info" | jq -r '.response.processId')
  lag=$(echo "$info" | jq -r '.response.lag // "N/A"')
  lag_format=$(format_time "$lag")
  sinceLagReported=$(echo "$info" | jq -r '.response.sinceLagReported // "N/A"')
  sinceLagReported_formt=$(format_time "$sinceLagReported")
  last=$(echo "$info" | jq -r '.response.lastStarted // "-"')
  csn=$(echo "$checkpoint" | jq -r '.response.current.input[0].current.csn // "-"')
  path=$(echo "$checkpoint" | jq -r '.response.current.output[0].current.path // "N/A"')
  name=$(echo "$checkpoint" | jq -r '.response.current.output[0].current.name // "N/A"')
  seq=$(echo "$checkpoint" | jq -r '.response.current.output[0].current.sequence // "N/A"')
  offset=$(echo "$checkpoint" | jq -r '.response.current.output[0].current.offset // "-"')
  formatted_date=$(date -d "${last%Z}" +"%Y-%m-%d %H:%M:%S")

  line=$(printf "%-10s %-10s %-12s %-16s %-18s %-25s %-40s %-7s %-8s %-10s %-10s \n" "$ext" "$status" "$pid" "$lag_format" "$sinceLagReported_formt" "$formatted_date" "$path" "$name" "$seq" "$offset" "$csn")

  output_lines+=("$ext|$line")

done

# Mostrar encabezado
echo -e "$header"

# Ordenar alfabéticamente por el nombre del proceso
for entry in "${output_lines[@]}"; do
  echo "$entry"
done | sort -t'|' -k1,1 | cut -d'|' -f2-



