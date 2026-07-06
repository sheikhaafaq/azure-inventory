# Architecture & Design Decisions

## Design Principles

1. **Modular** — Each service category is a separate file. Add a module without touching others.
2. **Resilient** — Every az command is wrapped in `run_az` which handles failures gracefully.
3. **Complete** — Collects everything: config + metrics + cost. SA never needs to go back for more data.
4. **Portable** — Pure bash. No dependencies beyond Azure CLI and standard Unix tools.
5. **Idempotent** — Safe to run multiple times. Output dir is timestamped.

## Why Bash (Not Python/Go)?

- Zero dependencies beyond `az` CLI
- Runs anywhere Azure CLI runs (Mac, Linux, Cloud Shell, WSL)
- Easy for ops teams to read, modify, and extend
- No package managers, virtual environments, or compilation needed

## Module Contract

Every module file in `modules/` must export:

```bash
collect_<name>()          # Inventory collection (resource configs)
collect_<name>_metrics()  # Utilization metrics (optional)
```

Both functions use shared utilities from `lib/common.sh`:
- `run_az <file> <command>` — Execute az command, handle errors
- `collect_metric <resource_id> <metric> <output_prefix>` — 90-day metric collection
- `log_section`, `log_error`, `log_warn`, `log_info` — Logging

## Error Handling Strategy

```
az command succeeds → write JSON to file, log INFO
az command fails   → write [] to file, log WARN, continue
                     (never stops the script)
```

Rationale: A failed command for one service shouldn't block collecting 87 others. The SA can check `export.log` for what's missing.

## Metrics Collection Strategy

Azure Monitor retains platform metrics for **93 days** but limits API queries to **30 days per call**.

Solution: 3 sequential API calls per metric:
```
[90d ago → 60d ago] + [60d ago → 30d ago] + [30d ago → now]
```

Each window creates a separate JSON file (`_60to90d.json`, `_30to60d.json`, `_last30d.json`).

Granularity: Daily (`P1D`) to keep file sizes manageable and provide enough data for trend analysis.

## Cost Data Strategy

Multiple views of the same billing data for different analysis needs:

| Granularity | Time Range | Purpose |
|-------------|-----------|---------|
| Line items | 6 months | Full audit trail |
| By service | 6 months | Top-N cost drivers |
| By resource | 1 month | Per-resource baseline |
| By meter | 3 months | Unit economics |
| By region | 3 months | Geographic distribution |
| Daily trend | Current month | Anomaly detection |

## File Naming Convention

```
<section_number>-<resource_type>.json
<section_number>-<resource_type>-<instance_name>.json
metrics/<service>/<resource>_<metric>_<timerange>.json
```

## Security Considerations

- Script requires **Reader** role (read-only, cannot modify anything)
- Cost data requires **Cost Management Reader** additionally
- Output contains infrastructure details — treat as confidential
- No secrets/keys are extracted (Key Vault contents are NOT read)
- RBAC assignments are collected (who has access to what)

## Limitations

- Azure CLI rate limits: ~12,000 requests/hour. Large subscriptions (1000+ resources) may hit limits.
- Resource Graph: Limited to 1000 results per query. Subscriptions with more need pagination (TODO).
- Some services require extensions (`az extension add --name <name>`). The script installs `resource-graph` automatically; others may need manual installation.
- Consumption API may not be available on all subscription types (CSP, EA, PAYG have different APIs).
