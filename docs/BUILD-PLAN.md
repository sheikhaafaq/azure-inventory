# Plan: Building an Azure Inventory Tool

## Research Findings — Existing Approaches

### 1. Microsoft ARI (Azure Resource Inventory)
- **URL:** https://github.com/microsoft/ARI (1.7K stars)
- **Language:** PowerShell
- **Output:** Excel spreadsheet
- **How it works:** Uses Azure Resource Graph (KQL) to query all resources, then formats into Excel sheets per resource type
- **Features:** Network topology diagrams (Draw.io), Security Center integration, Azure Advisor, Cost data, Tags
- **Limitations:** PowerShell-only, Excel output (not easily parseable by code), no utilization metrics

### 2. CloudQuery
- **URL:** https://cloudquery.io
- **Language:** Go
- **Output:** SQL database (PostgreSQL, SQLite, BigQuery, etc.)
- **How it works:** Syncs cloud provider APIs into a normalized SQL schema. Query with standard SQL.
- **Features:** Multi-cloud (Azure + AWS + GCP), 100+ resource types, scheduled syncs, policy-as-code
- **Limitations:** Requires database setup, more complex, SaaS pricing for platform features

### 3. Steampipe
- **URL:** https://steampipe.io
- **Language:** Go + HCL
- **Output:** SQL queries in terminal (real-time)
- **How it works:** Translates SQL queries into API calls on-the-fly. No sync/storage needed.
- **Features:** 100+ plugins, instant queries, dashboards, compliance checks
- **Limitations:** Real-time only (no historical), requires steampipe running, heavier for full export

### 4. Azure Resource Graph (Native)
- **URL:** Built into Azure (az graph query)
- **Language:** KQL (Kusto Query Language)
- **Output:** JSON
- **How it works:** Azure's native query engine across all resources. Instant, no setup.
- **Features:** Deep properties, cross-subscription, fast (indexed), 1000+ resource types
- **Limitations:** No utilization metrics, no cost data, 1000 row limit per query

### 5. Custom Scripts (az CLI / PowerShell)
- **Examples:** github.com/cloudchristoph/AzureInventory, various community scripts
- **Output:** CSV or JSON
- **How it works:** Loop through `az <service> list` commands per resource type
- **Features:** Simple, portable, customizable
- **Limitations:** Slow (sequential API calls), no deep properties without per-resource calls, fragile

### 6. Azure Inventory Gateway (.NET)
- **URL:** https://github.com/Azure-Samples/resource-inventory-gateway
- **Language:** .NET/C#
- **How it works:** REST API gateway that aggregates ARM API + Cost API data
- **Features:** Combines Resource Graph with Cost data, API-first design
- **Limitations:** Requires hosting, more complex setup

---

## Gap Analysis — What Existing Tools Miss

| Need for TCO | ARI | CloudQuery | Steampipe | Resource Graph | Custom Script |
|---|---|---|---|---|---|
| Resource configs | ✅ | ✅ | ✅ | ✅ | ✅ |
| Deep properties (IOPS, SKU) | ✅ | ✅ | ✅ | ✅ | Partial |
| Utilization metrics (CPU/Mem) | ❌ | ❌ | ❌ | ❌ | ✅ (if built) |
| Cost per resource | Partial | ❌ | ❌ | ❌ | ✅ (if built) |
| Multi-subscription | ✅ | ✅ | ✅ | ✅ | ✅ |
| No dependencies | ❌ (PS7) | ❌ (Go+DB) | ❌ (Go) | ✅ | ✅ (just az CLI) |
| Machine-readable output | ❌ (Excel) | ✅ (SQL) | ✅ (SQL) | ✅ (JSON) | ✅ (JSON) |
| Portable (run anywhere) | Partial | ❌ | ❌ | ✅ | ✅ |

**Key insight:** No existing tool combines ALL THREE: resource config + utilization metrics + cost data in a single portable tool.

---

## Recommended Approach

### Hybrid: Resource Graph (bulk) + az CLI (service-specific) + Monitor API (metrics) + Cost API

```
Layer 1: Resource Graph     → Bulk inventory (fast, deep properties)
Layer 2: az <service> list  → Service-specific details Graph doesn't cover
Layer 3: az monitor metrics → Utilization data (CPU, Memory, IOPS)
Layer 4: az cost management → Billing data per service/resource
```

This is what we built — and it fills the gap that NO existing tool covers.

---

## Build Plan

### Phase 1: Research & Design (Day 1)

| Task | Output |
|------|--------|
| Research existing tools (ARI, CloudQuery, Steampipe) | Comparison matrix |
| Identify gaps (metrics + cost + portability) | Requirements list |
| Define target consumer (SA for TCO) | Data requirements doc |
| Choose tech stack (bash + az CLI = zero deps) | Architecture decision |
| Design module structure | Project scaffold |

### Phase 2: Core Framework (Day 2)

| Task | Output |
|------|--------|
| Build shared library (logging, error handling, run_az) | `lib/common.sh` |
| Build metrics helper (3x30-day chunked collection) | `collect_metric()` function |
| Build main entry point with CLI flags | `bin/azure-inventory` |
| Add prerequisites check | Login/extension validation |
| Add config file support | `config/default.conf` |

### Phase 3: Modules — Inventory (Day 3-4)

| Module | Services | Priority |
|--------|----------|----------|
| `compute.sh` | VMs, VMSS, Disks, Batch | P0 (highest cost) |
| `databases.sh` | SQL, PostgreSQL, MySQL, Cosmos, Redis | P0 |
| `networking.sh` | VNets, LBs, Gateways, DNS | P0 |
| `storage.sh` | Storage Accounts, NetApp | P1 |
| `appservices.sh` | App Service, AKS, Functions | P1 |
| `integration.sh` | Service Bus, Event Hubs, APIM, AI, IoT | P2 |
| `security.sh` | Key Vault, RBAC, Policies, Monitoring | P2 |

### Phase 4: Metrics Collection (Day 5)

| Service | Metrics | Why |
|---------|---------|-----|
| VMs | CPU, Memory, Disk IOPS, Network | Right-sizing |
| SQL/Postgres/MySQL | CPU%, DTU%, Storage% | DB tier mapping |
| App Services | CPU%, Memory%, Requests | Plan sizing |
| Redis | CPU%, Memory%, Connections | Node type mapping |
| AKS | Node CPU%, Memory% | Node sizing |
| Storage | Capacity, Transactions, Egress | Cost modeling |
| LB/AppGW/NAT | Bytes, Connections | Throughput pricing |
| Event Hubs/Service Bus | CPU, Messages | Tier sizing |

### Phase 5: Cost Data (Day 6)

| Data | API | Timeframe |
|------|-----|-----------|
| Raw usage | `az consumption usage list` | 6 months |
| By service | `az cost management query` | 6 months |
| By resource | `az cost management query` | 1 month |
| By meter | `az cost management query` | 3 months |
| By location | `az cost management query` | 3 months |
| Daily trend | `az cost management query` | Current month |
| Reservations | `az reservations list` | All active |
| Price sheet | `az consumption pricesheet` | Current |
| Marketplace | `az consumption marketplace` | 3 months |

### Phase 6: Resource Graph (Day 6)

| Query | Purpose |
|-------|---------|
| All resources with properties | Single comprehensive view |
| VMs with license type | BYOL decisions |
| Disks with IOPS/throughput | Storage tier mapping |
| All networking resources | Topology understanding |

### Phase 7: Testing & Hardening (Day 7)

| Test | Method |
|------|--------|
| Bash syntax | `bash -n` on all files |
| Empty subscription | Run with 0 resources |
| Single module | `--modules compute` flag |
| Skip metrics | `--skip-metrics` flag |
| Error handling | Simulate failures (wrong RG, no permissions) |
| Large subscription | Test with 100+ resources |

### Phase 8: Documentation (Day 7-8)

| Document | Audience |
|----------|----------|
| README.md | Developer running the tool |
| DATA-GUIDE.md | SA consuming the output |
| CONTRIBUTING.md | Developer adding modules |
| ARCHITECTURE.md | Maintainer |
| CHANGELOG.md | Everyone |

### Phase 9: Packaging & Distribution (Day 8)

| Task | Output |
|------|--------|
| Makefile (run, lint, test, package) | Build automation |
| .gitignore | Clean repo |
| LICENSE (MIT) | Open source ready |
| GitHub repo | Public distribution |
| tar.gz package | Offline distribution |

---

## Key Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Language | Bash | Zero deps, runs anywhere az CLI runs |
| Output format | JSON | Machine-readable, preserves nesting |
| Architecture | Modular (1 file per category) | Easy to extend |
| Error strategy | Graceful (continue on failure) | One failure shouldn't block 87 other services |
| Metrics strategy | 3x30-day chunks | Azure API limit is 30 days per call |
| Cost strategy | Multiple views | Different analysis needs different granularity |
| CLI interface | Flags (--modules, --skip-metrics) | Flexible execution |

---

## Success Criteria

1. ✅ Runs with single command (`./bin/azure-inventory`)
2. ✅ Covers ALL billable Azure services (88+)
3. ✅ Includes utilization metrics (17 service types, up to 90 days)
4. ✅ Includes cost data (11 different views)
5. ✅ Zero errors on empty subscription
6. ✅ Graceful handling of permission issues
7. ✅ New module addable in < 5 minutes
8. ✅ SA can use output without asking for more data
9. ✅ Portable (no dependencies beyond az CLI)
10. ✅ Documented for all audiences

---

## Timeline Summary

| Day | Phase | Deliverable |
|-----|-------|-------------|
| 1 | Research + Design | Architecture doc, module list |
| 2 | Core Framework | lib/common.sh, bin/azure-inventory |
| 3-4 | Modules | 7 module files (all services) |
| 5 | Metrics | 17 service types, 90-day collection |
| 6 | Cost + Resource Graph | 11 cost files + deep queries |
| 7 | Testing | Lint, smoke test, error scenarios |
| 8 | Docs + Package | README, guides, Makefile, GitHub |

**Total: 8 working days from research to published repo.**
