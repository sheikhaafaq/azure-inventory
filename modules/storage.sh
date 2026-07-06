#!/bin/bash
# Module: storage.sh — Storage Accounts, Blob capacity

collect_storage() {
  log_section "4/15" "Storage Accounts..."
  run_az "$OUTPUT_DIR/04-storage-accounts.json" "az storage account list -o json"

  for ACCT in $(az storage account list --query "[].name" -o tsv 2>/dev/null); do
    RG=$(az storage account show --name "$ACCT" --query resourceGroup -o tsv 2>/dev/null)
    [ -z "$RG" ] && continue
    run_az "$OUTPUT_DIR/04-storage-capacity-${ACCT}.json" \
      "az monitor metrics list --resource '/subscriptions/$SUB_ID/resourceGroups/$RG/providers/Microsoft.Storage/storageAccounts/$ACCT' --metric 'UsedCapacity' --interval PT1H --aggregation Average --start-time '$D30_AGO' --end-time '$NOW' -o json"
  done
  # Additional storage
  run_az "$OUTPUT_DIR/04-netapp-accounts.json" "az netappfiles account list -o json"
  echo "  → Storage exported"
}

collect_storage_metrics() {
  echo "  [5k] Storage Accounts..."
  mkdir -p "$OUTPUT_DIR/metrics/storage"
  for ID in $(az storage account list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "UsedCapacity" "$OUTPUT_DIR/metrics/storage/${N}_capacity"
    collect_metric "$ID" "Transactions" "$OUTPUT_DIR/metrics/storage/${N}_transactions" "P1D" "Total"
    collect_metric "$ID" "Ingress" "$OUTPUT_DIR/metrics/storage/${N}_ingress" "P1D" "Total"
    collect_metric "$ID" "Egress" "$OUTPUT_DIR/metrics/storage/${N}_egress" "P1D" "Total"
  done
}
