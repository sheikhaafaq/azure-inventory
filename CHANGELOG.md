# Changelog

## [1.0.0] - 2026-07-06

### Added
- Initial release
- 7 modules covering 88+ Azure service types
- Utilization metrics for 17 service categories (up to 90 days)
- 11 cost data files (by service, resource, meter, region, daily)
- Resource Graph deep queries
- CLI flags: `--modules`, `--skip-metrics`, `--help`
- Error handling with `run_az` wrapper (graceful failures)
- Colored terminal output
- `export.log` with timestamped entries
- Prerequisites check (az CLI, login, extensions)
- Makefile: run, lint, test, package, install, clean
- Full documentation (README, DATA-GUIDE, CONTRIBUTING, ARCHITECTURE)

### Modules
- `compute.sh` — VMs, VMSS, Disks, Batch, Spring Apps, Service Fabric
- `storage.sh` — Storage Accounts, NetApp Files, capacity metrics
- `networking.sh` — VNets, LBs, Gateways, DNS, CDN, DDoS, Traffic Manager, Bastion
- `databases.sh` — SQL, SQL MI, PostgreSQL, MySQL, Cosmos DB, Redis, MariaDB
- `appservices.sh` — App Service, AKS, ACR, Container Apps, Functions
- `integration.sh` — Service Bus, Event Hubs, Event Grid, Logic Apps, APIM, Data Factory, Databricks, Synapse, IoT, AI, Maps, Arc
- `security.sh` — Key Vault, Firewall, RBAC, Policies, Monitoring, Backup, Cost, Resource Graph
