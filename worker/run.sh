#!/bin/bash

CONFIG_JSON="/config/config.json"
MASTER_KEY="${CRED_PASSWORD}"

EXTRACT_FILE="/data/extract.json"
PUMP_FILE="/data/pump.json"
REPLICAT_FILE="/data/replicat.json"

echo "OGG Worker Multi-Console iniciado"

if [ ! -f "$CONFIG_JSON" ]; then
  echo "ERROR: no existe $CONFIG_JSON"
  exit 1
fi

while true
do
  echo "=============================="
  date
  echo "[MODE] config.json"

  # buffers JSON
  EXTRACT_ALL=""
  PUMP_ALL=""
  REPL_ALL=""

  jq -c '.consoles[]?' "$CONFIG_JSON" | while read -r c
  do
    NAME=$(echo "$c" | jq -r '.name')
    HOST=$(echo "$c" | jq -r '.host')
    USER=$(echo "$c" | jq -r '.user')
    PASS_ENC=$(echo "$c" | jq -r '.pass_enc')

    PASS=$(echo "$PASS_ENC" \
      | openssl enc -aes-256-cbc -d -a -pass pass:$MASTER_KEY 2>/dev/null)

    echo "----- CONSOLE: $NAME ($HOST) -----"

    if ! curl -s "$HOST/health" >/dev/null; then
      echo "ERROR: no conecta $HOST"
      continue
    fi

    (
      export OGG_USER="$USER"
      export OGG_PASS="$PASS"

      # =====================
      # EXTRACT
      # =====================
      /scripts/ogg_extract_status.sh "$HOST" GE* \
      | awk -v ip="$HOST" 'NR>1 && NF>=6 {
        lag=$4" "$5
        printf "{\"ip\":\"%s\",\"process\":\"%s\",\"status\":\"%s\",\"lag\":\"%s\"}\n", ip, $1, $2, lag
      }' >> "$EXTRACT_FILE.tmp"

      # =====================
      # PUMP
      # =====================
      /scripts/ogg_pump_status.sh "$HOST" GEP* \
      | awk -v ip="$HOST" 'NR>1 && NF>=6 {
        lag=$4" "$5
        printf "{\"ip\":\"%s\",\"process\":\"%s\",\"status\":\"%s\",\"lag\":\"%s\"}\n", ip, $1, $2, lag
      }' >> "$PUMP_FILE.tmp"

      # =====================
      # REPLICAT
      # =====================
      /scripts/ogg_replicat_status.sh "$HOST" R* \
      | awk -v ip="$HOST" 'NR>1 && NF>=6 {
        lag=$4" "$5
        printf "{\"ip\":\"%s\",\"process\":\"%s\",\"status\":\"%s\",\"lag\":\"%s\"}\n", ip, $1, $2, lag
      }' >> "$REPLICAT_FILE.tmp"

    )

  done

  # =====================
  # FINALIZAR JSON
  # =====================
  jq -s '.' /data/extract.json.tmp > "$EXTRACT_FILE"
  jq -s '.' /data/pump.json.tmp > "$PUMP_FILE"
  jq -s '.' /data/replicat.json.tmp > "$REPLICAT_FILE"

  rm -f /data/*.tmp

  sleep 10
done
