# Azure Inventory Collector

> Complete Azure infrastructure inventory and utilization metrics extraction for TCO analysis and cloud migration planning.

## Overview

This tool collects **every detail** from an Azure subscription that a Solutions Architect needs to calculate Total Cost of Ownership (TCO) for migration planning. It extracts resource configurations, utilization metrics (up to 90 days), and cost data — all in JSON format.

## Quick Start

```bash
# 1. Login to Azure
az login
az account set --subscription "<subscription-id>"

# 2. Run full inventory
./bin/azure-inventory

# 3. Output is in ./azure-export-YYYYMMDD-XXXXXXXX/
```

## Prerequisites

| Requirement | Check | Install |
|-------------|-------|---------|
| Azure CLI | `az version` | `brew install azure-cli` |
| Logged in | `az account show` | `az login` |
| Python 3 | `python3 --version` | Optional (for summary) |
| Permissions | Reader role on subscription | Ask admin |

## Usage

```bash
# Full inventory (config + metrics + cost)
./bin/azure-inventory

# Skip metrics (faster — config + cost only)
./bin/azure-inventory --skip-metrics

# Run specific modules only
./bin/azure-inventory --modules compute,networking,databases

# Show help
./bin/azure-inventory --help
```

### Available Modules

| Module | What It Collects |
|--------|-----------------|
| `compute` | VMs, VMSS, Disks, Batch, Spring Apps, Service Fabric |
| `storage` | Storage Accounts, capacity metrics, NetApp Files |
| `networking` | VNets, Subnets, NSGs, LBs, App GW, VPN, ExpressRoute, NAT, DNS, CDN, Front Door, Bastion, DDoS, Traffic Manager |
| `databases` | SQL, SQL MI, PostgreSQL, MySQL, Cosmos DB, Redis, MariaDB, Elastic Pools |
| `appservices` | App Service Plans, Web Apps, AKS, ACR, Container Apps, Functions |
| `integration` | Service Bus, Event Hubs, Event Grid, Logic Apps, APIM, Data Factory, Databricks, Synapse, IoT, AI/ML, Maps, Arc |
| `security` | Key Vault, Firewall, RBAC, Policies, Monitoring, Backup, Cost, Resource Graph |

## Output Structure

```
azure-export-20260706-51722617/
│
├── 01-all-resources.json              # Complete resource list
│
├── 02-vms-full.json                   # All VMs (size, OS, license, state)
├── 02-vm-<name>.json                  # Per-VM detailed config
├── 02-vmss.json                       # VM Scale Sets
├── 02-batch-accounts.json             # Batch accounts
├── 02-spring-apps.json                # Spring Apps
├── 03-disks.json                      # All disks (size, IOPS, SKU)
│
├── 04-storage-accounts.json           # Storage accounts config
├── 04-storage-capacity-<name>.json    # Actual used GB per account
├── 04-netapp-accounts.json            # NetApp Files
│
├── 06-vnets.json                      # Virtual Networks
├── 06-subnets-<vnet>.json             # Subnets per VNet
├── 06-nsgs.json                       # Network Security Groups + rules
├── 06-public-ips.json                 # Public IP addresses
├── 06-load-balancers.json             # Load Balancers
├── 06-app-gateways.json               # Application Gateways
├── 06-vpn-gateways.json               # VPN Gateways
├── 06-expressroute.json               # ExpressRoute circuits
├── 06-nat-gateways.json               # NAT Gateways
├── 06-peerings.json                   # VNet Peerings
├── 06-private-endpoints.json          # Private Endpoints
├── 06-dns-public.json                 # Public DNS zones
├── 06-dns-private.json                # Private DNS zones
├── 06-cdn.json                        # CDN profiles
├── 06-frontdoor.json                  # Front Door profiles
├── 06-bastion.json                    # Bastion hosts
├── 06-ddos-protection.json            # DDoS Protection plans
├── 06-traffic-manager.json            # Traffic Manager profiles
├── 06-network-watcher.json            # Network Watchers
│
├── 07-sql-servers.json                # SQL Servers
├── 07-sql-db-<server>.json            # Databases per server
├── 07-sql-elasticpool-<server>.json   # Elastic pools
├── 07-sql-managed-instance.json       # SQL Managed Instances
├── 07-postgres.json                   # PostgreSQL Flexible Servers
├── 07-mysql.json                      # MySQL Flexible Servers
├── 07-cosmosdb.json                   # Cosmos DB accounts
├── 07-redis.json                      # Redis Cache instances
├── 07-mariadb.json                    # MariaDB servers
│
├── 08-app-service-plans.json          # App Service Plans (tier, workers)
├── 08-webapps.json                    # Web Apps
├── 08-autoscale-rules.json            # Auto-scale configurations
├── 09-aks.json                        # AKS clusters
├── 09-aks-nodepools-<cluster>.json    # Node pools per cluster
├── 09-acr.json                        # Container Registries
├── 09-container-apps.json             # Container Apps
├── 09-container-instances.json        # Container Instances
├── 10-functions.json                  # Function Apps
│
├── 10b-servicebus.json                # Service Bus namespaces
├── 10b-eventhubs.json                 # Event Hub namespaces
├── 10b-eventgrid-topics.json          # Event Grid topics
├── 10b-logic-apps.json                # Logic Apps
├── 10b-api-management.json            # API Management instances
├── 10b-data-factory.json              # Data Factory instances
├── 10c-databricks.json                # Databricks workspaces
├── 10c-hdinsight.json                 # HDInsight clusters
├── 10c-synapse.json                   # Synapse workspaces
├── 10c-stream-analytics.json          # Stream Analytics jobs
├── 10c-data-explorer.json             # Data Explorer clusters
├── 10d-cognitive-services.json        # Cognitive Services accounts
├── 10d-ml-workspaces.json             # ML workspaces
├── 10d-ai-search.json                 # AI Search services
├── 10e-iot-hubs.json                  # IoT Hubs
├── 10e-iot-dps.json                   # IoT Device Provisioning
├── 10g-static-web-apps.json           # Static Web Apps
├── 10g-signalr.json                   # SignalR services
├── 10g-web-pubsub.json                # Web PubSub services
├── 10h-communication-services.json    # Communication Services
├── 10h-maps.json                      # Azure Maps accounts
├── 10h-arc-servers.json               # Azure Arc servers
├── 10h-devtest-labs.json              # DevTest Labs
│
├── 10f-policy-assignments.json        # Policy assignments
├── 10f-custom-policies.json           # Custom policy definitions
├── 10f-management-groups.json         # Management group hierarchy
├── 10f-resource-locks.json            # Resource locks
├── 11-keyvaults.json                  # Key Vaults
├── 11-firewalls.json                  # Azure Firewalls
├── 11-rbac-assignments.json           # All RBAC role assignments
├── 12-log-analytics.json              # Log Analytics workspaces
├── 12-metric-alerts.json              # Metric alert rules
├── 12-action-groups.json              # Notification action groups
├── 13-backup-vaults.json              # Backup vaults
├── 13-snapshots.json                  # Disk snapshots
│
├── 14-consumption-usage.json          # Raw usage line items (6 months)
├── 14-cost-by-service.json            # Monthly cost per service
├── 14-cost-by-resource-group.json     # Cost per resource group
├── 14-cost-by-resource.json           # Cost per individual resource
├── 14-cost-by-meter.json              # Cost by billing meter
├── 14-cost-by-location.json           # Cost by Azure region
├── 14-daily-cost-trend.json           # Daily spend (current month)
├── 14-reservations.json               # Reserved Instances
├── 14-budgets.json                    # Budget configurations
├── 14-pricesheet.json                 # Current pricing
├── 14-marketplace.json                # 3rd party marketplace charges
│
├── 15-resource-graph-all.json         # All resources with deep properties
├── 15-rg-vms-detail.json              # VMs: size, OS, license, zones
├── 15-rg-disks-detail.json            # Disks: size, IOPS, throughput
├── 15-rg-networking.json              # All network resources
│
├── metrics/                           # Utilization metrics (up to 90 days)
│   ├── vm/<name>_cpu_last30d.json
│   ├── vm/<name>_cpu_30to60d.json
│   ├── vm/<name>_cpu_60to90d.json
│   ├── vm/<name>_memory_*.json
│   ├── vm/<name>_disk_read_iops_*.json
│   ├── vm/<name>_net_in_*.json
│   ├── appservice/<name>_cpu_*.json
│   ├── sql/<name>_cpu_*.json
│   ├── postgres/<name>_cpu_*.json
│   ├── redis/<name>_cpu_*.json
│   ├── cosmosdb/<name>_ru_*.json
│   ├── aks/<name>_cpu_*.json
│   ├── lb/<name>_bytes_*.json
│   ├── appgw/<name>_cpu_*.json
│   ├── storage/<name>_capacity_*.json
│   ├── functions/<name>_executions_*.json
│   ├── eventhubs/<name>_cpu_*.json
│   ├── servicebus/<name>_cpu_*.json
│   ├── apim/<name>_capacity_*.json
│   ├── natgw/<name>_bytes_*.json
│   └── vpn/<name>_bandwidth_*.json
│
└── export.log                         # Execution log (errors/warnings)
```

## Metrics Coverage

Azure retains platform metrics for **93 days**. The script collects in 3×30-day windows.

| Service | Metrics Collected | Granularity |
|---------|-------------------|-------------|
| VMs | CPU%, Memory, Disk IOPS R/W, Network In/Out | Daily (Avg, Max, Min) |
| App Services | CPU%, Memory%, Requests, Bytes Out | Daily |
| SQL Database | CPU%, DTU%, Storage%, Sessions% | Daily |
| PostgreSQL | CPU%, Memory%, IOPS, Network Out | Daily |
| MySQL | CPU%, Memory%, IO% | Daily |
| Redis | CPU%, Memory%, Server Load, Connections | Daily |
| Cosmos DB | RU Consumption%, Requests, Storage | Daily |
| AKS | Node CPU%, Memory%, Disk% | Daily |
| Load Balancers | Availability, Bytes | Daily |
| App Gateways | CPU%, Throughput, Requests | Daily |
| Storage Accounts | Capacity, Transactions, Ingress/Egress | Daily |
| Functions | Execution Count, CPU%, Memory% | Daily |
| Event Hubs | CPU, Messages In, Bytes In | Daily |
| Service Bus | CPU, Memory, Messages In | Daily |
| API Management | Capacity%, Requests | Daily |
| NAT Gateways | Bytes, SNAT Connections | Daily |
| VPN Gateways | Bandwidth, Tunnel In/Out | Daily |

## Cost Data

| File | Coverage | Use Case |
|------|----------|----------|
| `consumption-usage.json` | 6 months, every line item | Detailed billing audit |
| `cost-by-service.json` | 6 months, per service | Top cost drivers |
| `cost-by-resource-group.json` | 3 months, per RG | Team/project attribution |
| `cost-by-resource.json` | 1 month, per resource | Individual resource costs |
| `cost-by-meter.json` | 3 months, per meter | What you're billed for |
| `cost-by-location.json` | 3 months, per region | Regional cost analysis |
| `daily-cost-trend.json` | Current month, daily | Spike detection |
| `reservations.json` | All active | RI commitment mapping |
| `budgets.json` | All configured | Governance awareness |
| `pricesheet.json` | Current month | Unit pricing reference |
| `marketplace.json` | 3 months | 3rd party software costs |

## For Multiple Subscriptions

```bash
for SUB in $(az account list --query "[].id" -o tsv); do
  az account set --subscription "$SUB"
  ./bin/azure-inventory
done
```

## Makefile Commands

```bash
make help           # Show all commands
make run            # Full inventory + metrics
make run-fast       # Skip metrics (faster)
make lint           # Check bash syntax
make test           # Lint + smoke test
make package        # Create tar.gz for distribution
make install        # Symlink to /usr/local/bin
make clean          # Remove export directories
```

## Project Structure

```
azure-inventory/
├── bin/azure-inventory       # Main entry point (CLI)
├── lib/common.sh             # Shared utilities
├── modules/
│   ├── compute.sh            # VMs, VMSS, Disks, Batch
│   ├── storage.sh            # Storage Accounts, NetApp
│   ├── networking.sh         # VNets, LBs, Gateways, DNS
│   ├── databases.sh          # SQL, Postgres, MySQL, Cosmos, Redis
│   ├── appservices.sh        # App Service, AKS, Functions
│   ├── integration.sh        # Messaging, Analytics, AI, IoT, Web
│   └── security.sh           # Security, Monitoring, Backup, Cost, Graph
├── config/default.conf       # Configuration
├── docs/
│   ├── CONTRIBUTING.md       # How to add modules
│   ├── DATA-GUIDE.md         # What each field means for SA
│   └── ARCHITECTURE.md       # Design decisions
├── Makefile
└── README.md
```

## Requirements & Permissions

Minimum Azure role: **Reader** on the subscription.

For full cost data: **Cost Management Reader** or **Billing Reader** additionally.

## License

MIT
