#!/bin/bash
# ═══════════════════════════════════════════════════════════════════
# azure-inventory/lib/common.sh
# Shared utilities: logging, error handling, az wrappers, metrics
# ═══════════════════════════════════════════════════════════════════

# ─── Global State ─────────────────────────────────────────────────
export ERRORS=0
export WARNINGS=0
export SECONDS=0

# ─── Colors (disable if not a terminal) ──────────────────────────
if [ -t 1 ]; then
  RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'
  BLUE='\033[0;34m'; NC='\033[0m'
else
  RED=''; GREEN=''; YELLOW=''; BLUE=''; NC=''
fi

# ─── Logging ──────────────────────────────────────────────────────
log_error() {
  echo -e "  ${RED}✗ ERROR:${NC} $1" >&2
  ERRORS=$((ERRORS + 1))
  echo "[ERROR] $(date +%H:%M:%S) $1" >> "$LOG_FILE"
}

log_warn() {
  WARNINGS=$((WARNINGS + 1))
  echo "[WARN]  $(date +%H:%M:%S) $1" >> "$LOG_FILE"
}

log_info() {
  echo "[INFO]  $(date +%H:%M:%S) $1" >> "$LOG_FILE"
}

log_section() {
  echo -e "${BLUE}[$1]${NC} $2"
}

# ─── az Command Wrapper ──────────────────────────────────────────
# Usage: run_az <output_file> <az command as string>
# On failure: writes [] to file, logs warning, continues
run_az() {
  local OUTPUT_FILE="$1"
  shift
  local CMD="$*"

  if OUTPUT=$(eval "$CMD" 2>/dev/null); then
    echo "$OUTPUT" > "$OUTPUT_FILE"
    log_info "OK: $(basename $OUTPUT_FILE)"
  else
    echo "[]" > "$OUTPUT_FILE"
    log_warn "Failed: $CMD → $(basename $OUTPUT_FILE)"
  fi
}

# ─── Metrics Collection ──────────────────────────────────────────
# Usage: collect_metric <resource_id> <metric_name> <output_prefix> [interval] [aggregation]
# Collects in 3x30-day windows (up to 90 days)
collect_metric() {
  local RES_ID="$1" METRIC="$2" OUT="$3"
  local INTERVAL="${4:-P1D}" AGG="${5:-Average Maximum Minimum}"
  local BASE_CMD="az monitor metrics list --resource '$RES_ID' --metric '$METRIC' --interval $INTERVAL --aggregation $AGG"

  eval "$BASE_CMD --start-time '$D30_AGO' --end-time '$NOW' -o json" > "${OUT}_last30d.json" 2>/dev/null || {
    echo "{}" > "${OUT}_last30d.json"
    log_warn "Metric unavailable: $METRIC on $(basename "$RES_ID")"
    return
  }
  eval "$BASE_CMD --start-time '$D60_AGO' --end-time '$D30_AGO' -o json" > "${OUT}_30to60d.json" 2>/dev/null || echo "{}" > "${OUT}_30to60d.json"
  eval "$BASE_CMD --start-time '$D90_AGO' --end-time '$D60_AGO' -o json" > "${OUT}_60to90d.json" 2>/dev/null || echo "{}" > "${OUT}_60to90d.json"
}

# ─── Time Range Setup ─────────────────────────────────────────────
setup_time_ranges() {
  export NOW=$(date +%Y-%m-%dT%H:%M:%SZ)
  export D30_AGO=$(date -v-30d +%Y-%m-%dT00:00:00Z 2>/dev/null || date -d '30 days ago' +%Y-%m-%dT00:00:00Z)
  export D60_AGO=$(date -v-60d +%Y-%m-%dT00:00:00Z 2>/dev/null || date -d '60 days ago' +%Y-%m-%dT00:00:00Z)
  export D90_AGO=$(date -v-90d +%Y-%m-%dT00:00:00Z 2>/dev/null || date -d '90 days ago' +%Y-%m-%dT00:00:00Z)
}

# ─── Prerequisites Check ─────────────────────────────────────────
check_prerequisites() {
  echo "Checking prerequisites..."

  if ! command -v az &>/dev/null; then
    echo -e "  ${RED}✗${NC} Azure CLI not installed. Run: brew install azure-cli"
    exit 1
  fi
  echo -e "  ${GREEN}✓${NC} Azure CLI $(az version --query '"azure-cli"' -o tsv 2>/dev/null)"

  if ! az account show &>/dev/null; then
    echo -e "  ${RED}✗${NC} Not logged in. Run: az login"
    exit 1
  fi
  echo -e "  ${GREEN}✓${NC} Logged in"

  if command -v python3 &>/dev/null; then
    echo -e "  ${GREEN}✓${NC} Python3 found"
  else
    echo -e "  ${YELLOW}⚠${NC} Python3 not found (summary will be skipped)"
  fi

  if ! az extension show --name resource-graph &>/dev/null; then
    echo "  → Installing resource-graph extension..."
    az extension add --name resource-graph 2>/dev/null
  fi
  echo -e "  ${GREEN}✓${NC} resource-graph extension ready"
  echo ""
}

# ─── Summary Report ──────────────────────────────────────────────
print_summary() {
  local DURATION=$SECONDS
  echo ""
  echo "═══════════════════════════════════════════════════"
  echo " EXPORT COMPLETE!"
  echo " Output: $OUTPUT_DIR/"
  echo " Duration: $((DURATION / 60))m $((DURATION % 60))s"
  echo " Errors: $ERRORS | Warnings: $WARNINGS"
  echo " Log: $LOG_FILE"
  echo "═══════════════════════════════════════════════════"
  echo ""

  if command -v python3 &>/dev/null; then
    echo "Resource counts:"
    python3 -c "
import json
from collections import Counter
try:
    resources = json.load(open('$OUTPUT_DIR/01-all-resources.json'))
    counts = Counter(r.get('type','unknown') for r in resources)
    print(f'  Total resources: {len(resources)}')
    for rtype, count in counts.most_common(20):
        print(f'  {count:>4}x {rtype}')
except Exception as e:
    print(f'  Could not parse: {e}')
" 2>/dev/null
  fi

  echo ""
  if [ $ERRORS -gt 0 ]; then
    echo -e "${YELLOW}⚠ Completed with $ERRORS error(s). Check $LOG_FILE${NC}"
  else
    echo -e "${GREEN}✓ Completed successfully with no errors.${NC}"
  fi
  echo ""
}
