#!/bin/bash
# Module: appservices.sh — App Service, Containers, Functions

collect_appservices() {
  log_section "8/15" "App Services..."
  run_az "$OUTPUT_DIR/08-app-service-plans.json" "az appservice plan list -o json"
  run_az "$OUTPUT_DIR/08-webapps.json" "az webapp list -o json"

  echo "[]" > "$OUTPUT_DIR/08-autoscale-rules.json"
  for PLAN_ID in $(az appservice plan list --query "[].id" -o tsv 2>/dev/null); do
    az monitor autoscale list --query "[?targetResourceUri=='$PLAN_ID']" \
      -o json >> "$OUTPUT_DIR/08-autoscale-rules.json" 2>/dev/null
  done
  echo "  → App Services exported"

  log_section "9/15" "Containers..."
  run_az "$OUTPUT_DIR/09-aks.json" "az aks list -o json"
  az aks list --query "[].{name:name,rg:resourceGroup}" -o tsv 2>/dev/null | while IFS=$'\t' read -r CL_NAME CL_RG; do
    [ -z "$CL_NAME" ] && continue
    run_az "$OUTPUT_DIR/09-aks-nodepools-${CL_NAME}.json" "az aks nodepool list --cluster-name '$CL_NAME' --resource-group '$CL_RG' -o json"
  done
  run_az "$OUTPUT_DIR/09-acr.json" "az acr list -o json"
  run_az "$OUTPUT_DIR/09-container-apps.json" "az containerapp list -o json"
  run_az "$OUTPUT_DIR/09-container-instances.json" "az container list -o json"
  echo "  → Containers exported"

  log_section "10/15" "Serverless / Functions..."
  run_az "$OUTPUT_DIR/10-functions.json" "az functionapp list -o json"
  echo "  → Functions exported"
}

collect_appservices_metrics() {
  echo "  [5b] App Services..."
  mkdir -p "$OUTPUT_DIR/metrics/appservice"
  for ID in $(az webapp list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "CpuPercentage" "$OUTPUT_DIR/metrics/appservice/${N}_cpu"
    collect_metric "$ID" "MemoryPercentage" "$OUTPUT_DIR/metrics/appservice/${N}_memory"
    collect_metric "$ID" "Requests" "$OUTPUT_DIR/metrics/appservice/${N}_requests" "P1D" "Total"
    collect_metric "$ID" "BytesSent" "$OUTPUT_DIR/metrics/appservice/${N}_bytes_out" "P1D" "Total"
  done

  echo "  [5h] AKS..."
  mkdir -p "$OUTPUT_DIR/metrics/aks"
  for ID in $(az aks list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "node_cpu_usage_percentage" "$OUTPUT_DIR/metrics/aks/${N}_cpu"
    collect_metric "$ID" "node_memory_rss_percentage" "$OUTPUT_DIR/metrics/aks/${N}_memory"
    collect_metric "$ID" "node_disk_usage_percentage" "$OUTPUT_DIR/metrics/aks/${N}_disk"
  done

  echo "  [5l] Functions..."
  mkdir -p "$OUTPUT_DIR/metrics/functions"
  for ID in $(az functionapp list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "FunctionExecutionCount" "$OUTPUT_DIR/metrics/functions/${N}_executions" "P1D" "Total"
    collect_metric "$ID" "CpuPercentage" "$OUTPUT_DIR/metrics/functions/${N}_cpu"
    collect_metric "$ID" "MemoryPercentage" "$OUTPUT_DIR/metrics/functions/${N}_memory"
  done
}
