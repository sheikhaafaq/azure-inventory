#!/bin/bash
# Module: databases.sh — SQL, PostgreSQL, MySQL, Cosmos, Redis

collect_databases() {
  log_section "7/15" "Databases..."

  run_az "$OUTPUT_DIR/07-sql-servers.json" "az sql server list -o json"
  az sql server list --query "[].{name:name,rg:resourceGroup}" -o tsv 2>/dev/null | while IFS=$'\t' read -r SRV_NAME SRV_RG; do
    [ -z "$SRV_NAME" ] && continue
    run_az "$OUTPUT_DIR/07-sql-db-${SRV_NAME}.json" "az sql db list --server '$SRV_NAME' --resource-group '$SRV_RG' -o json"
    run_az "$OUTPUT_DIR/07-sql-elasticpool-${SRV_NAME}.json" "az sql elastic-pool list --server '$SRV_NAME' --resource-group '$SRV_RG' -o json"
  done

  run_az "$OUTPUT_DIR/07-postgres.json" "az postgres flexible-server list -o json"
  run_az "$OUTPUT_DIR/07-mysql.json" "az mysql flexible-server list -o json"
  run_az "$OUTPUT_DIR/07-cosmosdb.json" "az cosmosdb list -o json"
  run_az "$OUTPUT_DIR/07-redis.json" "az redis list -o json"
  run_az "$OUTPUT_DIR/07-mariadb.json" "az mariadb server list -o json"
  run_az "$OUTPUT_DIR/07-sql-managed-instance.json" "az sql mi list -o json"
  echo "  → Databases exported"
}

collect_database_metrics() {
  echo "  [5c] SQL Databases..."
  mkdir -p "$OUTPUT_DIR/metrics/sql"
  for ID in $(az resource list --resource-type "Microsoft.Sql/servers/databases" --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "cpu_percent" "$OUTPUT_DIR/metrics/sql/${N}_cpu"
    collect_metric "$ID" "dtu_consumption_percent" "$OUTPUT_DIR/metrics/sql/${N}_dtu"
    collect_metric "$ID" "storage_percent" "$OUTPUT_DIR/metrics/sql/${N}_storage"
    collect_metric "$ID" "sessions_percent" "$OUTPUT_DIR/metrics/sql/${N}_sessions"
  done

  echo "  [5d] PostgreSQL..."
  mkdir -p "$OUTPUT_DIR/metrics/postgres"
  for ID in $(az postgres flexible-server list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "cpu_percent" "$OUTPUT_DIR/metrics/postgres/${N}_cpu"
    collect_metric "$ID" "memory_percent" "$OUTPUT_DIR/metrics/postgres/${N}_memory"
    collect_metric "$ID" "iops" "$OUTPUT_DIR/metrics/postgres/${N}_iops"
  done

  echo "  [5e] MySQL..."
  mkdir -p "$OUTPUT_DIR/metrics/mysql"
  for ID in $(az mysql flexible-server list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "cpu_percent" "$OUTPUT_DIR/metrics/mysql/${N}_cpu"
    collect_metric "$ID" "memory_percent" "$OUTPUT_DIR/metrics/mysql/${N}_memory"
    collect_metric "$ID" "io_consumption_percent" "$OUTPUT_DIR/metrics/mysql/${N}_io"
  done

  echo "  [5f] Redis..."
  mkdir -p "$OUTPUT_DIR/metrics/redis"
  for ID in $(az redis list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "percentProcessorTime" "$OUTPUT_DIR/metrics/redis/${N}_cpu"
    collect_metric "$ID" "usedmemorypercentage" "$OUTPUT_DIR/metrics/redis/${N}_memory"
    collect_metric "$ID" "serverLoad" "$OUTPUT_DIR/metrics/redis/${N}_load"
  done

  echo "  [5g] Cosmos DB..."
  mkdir -p "$OUTPUT_DIR/metrics/cosmosdb"
  for ID in $(az cosmosdb list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "NormalizedRUConsumption" "$OUTPUT_DIR/metrics/cosmosdb/${N}_ru"
    collect_metric "$ID" "TotalRequests" "$OUTPUT_DIR/metrics/cosmosdb/${N}_requests" "P1D" "Total"
  done
}
