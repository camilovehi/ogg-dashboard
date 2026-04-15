#!/bin/bash

# Validar argumentos
if [ -z "$1" ]; then
  echo "Uso: $0 <host|ip> [filtro]"
  exit 1
fi

HOST="$1"
FILTER="$2"

URL="http://$HOST/services/v2/sources"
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

# Obtener lista de Distribution Paths
dist_paths=$(curl -s --insecure -u "$OGG_USER:$OGG_PASS" "$URL" | jq -r '.response.items[] | .name')

# Si se pasa filtro, aplicarlo
if [ -n "$FILTER" ]; then
  # Convertir filtro con wildcard * a expresión regex compatible con grep -E
  regex_filter="^${FILTER//\*/.*}$"

  dist_paths=$(echo "$dist_paths" | grep -iE "$regex_filter")
  
  if [ -z "$dist_paths" ]; then
    echo "No matching dist_paths found for filter: '$FILTER'"
    exit 0
  fi
fi

# Encabezado
header=$(printf "%-10s %-10s %-12s %-16s %-18s %-22s %-20s %-7s %-8s %-12s %-2s %-20s %-7s %-8s %-10s \n" \
  "PROCESS" "STATUS" "PID" "LAG" "SinceLagReported" "LAST" \
  "I_PATH" "I_TRA" "I_SEQ" "I_OFSET" "->" "O_PATH" "O_TRA" "O_SEQ" "O_OFSET")

# Inicializar array para las líneas
output_lines=()

# Recorrer cada replicat
for pump in $dist_paths; do
  process=$(curl -s --insecure -u "$OGG_USER:$OGG_PASS" "$URL/$pump")
  info=$(curl -s --insecure -u "$OGG_USER:$OGG_PASS" "$URL/$pump/info")
  checkpoint=$(curl -s --insecure -u "$OGG_USER:$OGG_PASS" "$URL/$pump/checkpoints")

  status=$(echo "$process" | jq -r '.response.status')
  pid=$(echo "$info" | jq -r '.response.processId')
  lag=$(echo "$info" | jq -r '.response.lag // 0')
  lag_format=$(format_time "$lag")
  sinceLagReported=$(echo "$info" | jq -r '.response.sinceLagReported // 0')
  sinceLagReported_formt=$(format_time "$sinceLagReported")
  last=$(echo "$info" | jq -r '.response.lastStarted // "-"')
  formatted_date=$(date -d "${last%Z}" +"%Y-%m-%d %H:%M:%S")

  i_path=$(echo "$checkpoint" | jq -r '.response.current.input[0].current.path // "N/A"')
  i_name=$(echo "$checkpoint" | jq -r '.response.current.input[0].current.name // "N/A"')
  i_seq=$(echo  "$checkpoint" | jq -r '.response.current.input[0].current.sequence // "N/A"')
  i_offset=$(echo "$checkpoint" | jq -r '.response.current.input[0].current.offset // "-"')

  o_path=$(echo "$checkpoint" | jq -r '.response.current.output[0].current.path // "N/A"')
  o_name=$(echo "$checkpoint" | jq -r '.response.current.output[0].current.name // "N/A"')
  o_seq=$(echo  "$checkpoint" | jq -r '.response.current.output[0].current.sequence // "N/A"')
  o_offset=$(echo "$checkpoint" | jq -r '.response.current.output[0].current.offset // "-"')

  # Ajustar o_seq si el o_offset es 1367
  if [[ "$o_offset" == "1367" && "$o_seq" =~ ^[0-9]+$ ]]; then
    o_seq=$((o_seq - 1))
  fi

  # Guardar la línea con el nombre del proceso como clave para ordenar
  line=$(printf "%-10s %-10s %-12s %-16s %-18s %-22s %-20s %-7s %-8s %-12s %-2s %-20s %-7s %-8s %-10s \n" \
    "$pump" "$status" "$pid" "$lag_format" "$sinceLagReported_formt" "$formatted_date" \
    "$i_path" "$i_name" "$i_seq" "$i_offset" "->" "$o_path" "$o_name" "$o_seq" "$o_offset")

  output_lines+=("$pump|$line")
done

# Mostrar encabezado
echo -e "$header"

# Ordenar alfabéticamente por el nombre del proceso
for entry in "${output_lines[@]}"; do
  echo "$entry"
done | sort -t'|' -k1,1 | cut -d'|' -f2-


