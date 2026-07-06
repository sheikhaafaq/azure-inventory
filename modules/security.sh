#!/bin/bash
# Module: security.sh — Security, Monitoring, Backup, Cost, Governance, Resource Graph

collect_security() {
  log_section "10f/15" "Governance..."
  run_az "$OUTPUT_DIR/10f-policy-assignments.json" "az policy assignment list -o json"
  run_az "$OUTPUT_DIR/10f-custom-policies.json" "az policy definition list --custom-only -o json"
  run_az "$OUTPUT_DIR/10f-management-groups.json" "az account management-group list -o json"
  run_az "$OUTPUT_DIR/10f-resource-locks.json" "az lock list -o json"
  echo "  → Governance exported"

  log_section "11/15" "Security & Identity..."
  run_az "$OUTPUT_DIR/11-keyvaults.json" "az keyvault list -o json"
  run_az "$OUTPUT_DIR/11-firewalls.json" "az network firewall list -o json"
  run_az "$OUTPUT_DIR/11-rbac-assignments.json" "az role assignment list --all -o json"
  echo "  → Security exported"

  log_section "12/15" "Monitoring..."
  run_az "$OUTPUT_DIR/12-log-analytics.json" "az monitor log-analytics workspace list -o json"
  run_az "$OUTPUT_DIR/12-metric-alerts.json" "az monitor metrics alert list -o json"
  run_az "$OUTPUT_DIR/12-action-groups.json" "az monitor action-group list -o json"
  echo "  → Monitoring exported"

  log_section "13/15" "Backup & DR..."
  run_az "$OUTPUT_DIR/13-backup-vaults.json" "az backup vault list -o json"
  run_az "$OUTPUT_DIR/13-snapshots.json" "az snapshot list -o json"
  echo "  → Backup exported"
}

collect_cost() {
  log_section "14/15" "Cost Data (this may take a minute)..."

  local START_6M=$(date -v-6m +%Y-%m-01 2>/dev/null || date -d "6 months ago" +%Y-%m-01)
  local START_3M=$(date -v-3m +%Y-%m-01 2>/dev/null || date -d "3 months ago" +%Y-%m-01)
  local START_1M=$(date -v-1m +%Y-%m-01 2>/dev/null || date -d "1 month ago" +%Y-%m-01)
  local END_DATE=$(date +%Y-%m-%d)
  local THIS_MONTH_START=$(date +%Y-%m-01)

  # Full consumption usage (6 months) — detailed line items
  run_az "$OUTPUT_DIR/14-consumption-usage.json" \
    "az consumption usage list --start-date '$START_6M' --end-date '$END_DATE' -o json"

  # Cost by SERVICE (monthly breakdown via Cost Management)
  run_az "$OUTPUT_DIR/14-cost-by-service.json" \
    "az cost management query --type ActualCost --timeframe Custom \
      --time-period-from '$START_6M' --time-period-to '$END_DATE' \
      --dataset-aggregation '{\"totalCost\":{\"name\":\"Cost\",\"function\":\"Sum\"}}' \
      --dataset-grouping '[{\"type\":\"Dimension\",\"name\":\"ServiceName\"},{\"type\":\"Dimension\",\"name\":\"BillingMonth\"}]' \
      -o json"

  # Cost by RESOURCE GROUP
  run_az "$OUTPUT_DIR/14-cost-by-resource-group.json" \
    "az cost management query --type ActualCost --timeframe Custom \
      --time-period-from '$START_3M' --time-period-to '$END_DATE' \
      --dataset-aggregation '{\"totalCost\":{\"name\":\"Cost\",\"function\":\"Sum\"}}' \
      --dataset-grouping '[{\"type\":\"Dimension\",\"name\":\"ResourceGroup\"},{\"type\":\"Dimension\",\"name\":\"ServiceName\"}]' \
      -o json"

  # Cost by RESOURCE (individual resource costs - last 1 month for granularity)
  run_az "$OUTPUT_DIR/14-cost-by-resource.json" \
    "az cost management query --type ActualCost --timeframe Custom \
      --time-period-from '$START_1M' --time-period-to '$END_DATE' \
      --dataset-aggregation '{\"totalCost\":{\"name\":\"Cost\",\"function\":\"Sum\"}}' \
      --dataset-grouping '[{\"type\":\"Dimension\",\"name\":\"ResourceId\"},{\"type\":\"Dimension\",\"name\":\"ServiceName\"}]' \
      -o json"

  # Cost by METER CATEGORY (what you're charged for: compute hours, storage GB, etc.)
  run_az "$OUTPUT_DIR/14-cost-by-meter.json" \
    "az cost management query --type ActualCost --timeframe Custom \
      --time-period-from '$START_3M' --time-period-to '$END_DATE' \
      --dataset-aggregation '{\"totalCost\":{\"name\":\"Cost\",\"function\":\"Sum\"}}' \
      --dataset-grouping '[{\"type\":\"Dimension\",\"name\":\"MeterCategory\"},{\"type\":\"Dimension\",\"name\":\"MeterSubCategory\"}]' \
      -o json"

  # Cost by LOCATION (region-wise spend)
  run_az "$OUTPUT_DIR/14-cost-by-location.json" \
    "az cost management query --type ActualCost --timeframe Custom \
      --time-period-from '$START_3M' --time-period-to '$END_DATE' \
      --dataset-aggregation '{\"totalCost\":{\"name\":\"Cost\",\"function\":\"Sum\"}}' \
      --dataset-grouping '[{\"type\":\"Dimension\",\"name\":\"ResourceLocation\"},{\"type\":\"Dimension\",\"name\":\"ServiceName\"}]' \
      -o json"

  # DAILY cost trend (last 30 days — for identifying spikes)
  run_az "$OUTPUT_DIR/14-daily-cost-trend.json" \
    "az cost management query --type ActualCost --timeframe MonthToDate \
      --dataset-aggregation '{\"totalCost\":{\"name\":\"Cost\",\"function\":\"Sum\"}}' \
      --dataset-grouping '[{\"type\":\"Dimension\",\"name\":\"ServiceName\"}]' \
      -o json"

  # Reservations & Savings Plans
  run_az "$OUTPUT_DIR/14-reservations.json" "az reservations reservation-order list -o json"

  # Budgets (if any configured)
  run_az "$OUTPUT_DIR/14-budgets.json" "az consumption budget list -o json"

  # Price sheet (current pricing for resources in subscription)
  run_az "$OUTPUT_DIR/14-pricesheet.json" \
    "az consumption pricesheet show --billing-period-name $(date +%Y%m) -o json"

  # Marketplace charges (3rd party)
  run_az "$OUTPUT_DIR/14-marketplace.json" \
    "az consumption marketplace list --start-date '$START_3M' --end-date '$END_DATE' -o json"

  echo "  → Cost data exported (6-month usage, by service/resource/meter/location/daily)"
}

collect_resource_graph() {
  log_section "15/15" "Resource Graph (deep inventory)..."

  run_az "$OUTPUT_DIR/15-resource-graph-all.json" \
    "az graph query -q 'Resources | project name, type, location, resourceGroup, sku, kind, tags, properties, identity, zones, managedBy | order by type asc' --first 1000 -o json"

  run_az "$OUTPUT_DIR/15-rg-vms-detail.json" \
    "az graph query -q 'Resources | where type == \"microsoft.compute/virtualmachines\" | extend vmSize = properties.hardwareProfile.vmSize, osType = properties.storageProfile.osDisk.osType, osDiskSize = properties.storageProfile.osDisk.diskSizeGB, licenseType = properties.licenseType, zone = zones[0], dataDisks = array_length(properties.storageProfile.dataDisks) | project name, resourceGroup, location, vmSize, osType, osDiskSize, licenseType, zone, dataDisks, tags' --first 1000 -o json"

  run_az "$OUTPUT_DIR/15-rg-disks-detail.json" \
    "az graph query -q 'Resources | where type == \"microsoft.compute/disks\" | extend diskSize = properties.diskSizeGB, skuName = sku.name, iops = properties.diskIOPSReadWrite, throughput = properties.diskMBpsReadWrite, state = properties.diskState, tier = properties.tier, osType = properties.osType | project name, resourceGroup, location, diskSize, skuName, iops, throughput, state, tier, osType' --first 1000 -o json"

  run_az "$OUTPUT_DIR/15-rg-networking.json" \
    "az graph query -q 'Resources | where type startswith \"microsoft.network\" | project name, type, location, resourceGroup, sku, properties' --first 1000 -o json"

  echo "  → Resource Graph exported"
}
