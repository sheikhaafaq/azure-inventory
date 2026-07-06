# Contributing

## Adding a New Module

1. Create a file in `modules/` (e.g., `modules/newservice.sh`)
2. Define two functions:
   - `collect_newservice` — inventory collection
   - `collect_newservice_metrics` — utilization metrics

### Template

```bash
#!/bin/bash
# Module: newservice.sh — Description

collect_newservice() {
  log_section "XX/15" "New Service..."
  run_az "$OUTPUT_DIR/XX-newservice.json" "az newservice list -o json"
  echo "  → New Service exported"
}

collect_newservice_metrics() {
  echo "  [5x] New Service..."
  mkdir -p "$OUTPUT_DIR/metrics/newservice"
  for ID in $(az newservice list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "MetricName" "$OUTPUT_DIR/metrics/newservice/${N}_metric"
  done
}
```

3. Source it in `bin/azure-inventory`:
```bash
source "$SCRIPT_DIR/modules/newservice.sh"
```

4. Add calls in the run section:
```bash
should_run "newservice" && collect_newservice
# and in metrics section:
should_run "newservice" && collect_newservice_metrics
```

5. Update `--help` text with the new module name.

## Conventions

- Every `az` command goes through `run_az` (for error handling + logging)
- Every metric goes through `collect_metric` (for 90-day chunked collection)
- Use `2>/dev/null` on list commands that may not have the extension installed
- File naming: `<section_number>-<service>.json`
- Metrics naming: `metrics/<service>/<resource>_<metric>_<timerange>.json`

## Testing

```bash
# Full run
make run

# Single module
./bin/azure-inventory --modules compute --skip-metrics

# Check for bash errors
make lint
```

## Finding Azure Monitor Metrics

To find which metrics a service supports:
```bash
# List available metrics for a resource
az monitor metrics list-definitions --resource <resource-id> -o table
```

Reference: https://learn.microsoft.com/azure/azure-monitor/reference/metrics-index
