# Data Guide — For Solutions Architects

This guide explains what each exported field means and why it matters for TCO calculation.

---

## 02 - Compute (VMs)

| Field | What It Is | Why SA Needs It |
|-------|-----------|-----------------|
| `hardwareProfile.vmSize` | Azure VM SKU (e.g., Standard_D4s_v5) | Map to equivalent EC2 instance type |
| `storageProfile.osDisk.osType` | Windows or Linux | Windows = license cost on target cloud |
| `licenseType` | `Windows_Server` = Azure Hybrid Benefit | Determines BYOL eligibility on target |
| `zones` | Availability Zone placement | Multi-AZ requirement on target |
| `powerState` | Running / Deallocated / Stopped | Only running VMs have active cost |
| `storageProfile.dataDisks[]` | Attached data disks (count, size) | Maps to target cloud block storage |
| `storageProfile.imageReference` | OS image (Ubuntu, RHEL, Windows 2022) | License implications |

## 03 - Disks

| Field | What It Is | Why SA Needs It |
|-------|-----------|-----------------|
| `sku.name` | Premium_LRS, Standard_SSD_LRS, UltraSSD_LRS | Maps to target storage tier (gp3, io2, etc.) |
| `diskSizeGb` | Provisioned size | Direct size mapping |
| `diskIOPSReadWrite` | Provisioned IOPS | Must match or exceed on target |
| `diskMBpsReadWrite` | Provisioned throughput (MB/s) | Throughput requirement |
| `diskState` | Attached / Unattached / Reserved | Unattached = wasted cost |
| `tier` | Performance tier (if boosted) | Higher tier = higher cost on target |

## 04 - Storage Accounts

| Field | What It Is | Why SA Needs It |
|-------|-----------|-----------------|
| `sku.name` | Standard_LRS / GRS / ZRS / RAGRS | Replication level → target storage class |
| `kind` | StorageV2 / BlobStorage | Type of storage |
| `accessTier` | Hot / Cool / Archive | Maps to target access tiers |
| `UsedCapacity` (metrics) | Actual GB stored | Real cost basis (not provisioned) |

## 06 - Networking

| Resource | Key Fields | Why SA Needs It |
|----------|-----------|-----------------|
| VNet | `addressSpace.addressPrefixes` | VPC CIDR design on target |
| Subnet | `addressPrefix`, `networkSecurityGroup` | Subnet + SG mapping |
| NSG | `securityRules[]` | Security group rules on target |
| Public IP | `sku.name`, count | Each public IP has monthly cost |
| Load Balancer | `sku.name` (Standard/Basic) | Maps to target LB type |
| App Gateway | `sku.tier`, `sku.capacity` | WAF tier + capacity units |
| VPN Gateway | `sku.name` (VpnGw1-5) | VPN bandwidth/cost on target |
| ExpressRoute | `bandwidthInMbps`, `peeringType` | Dedicated connectivity cost |
| NAT Gateway | count | Target NAT cost (data processing!) |
| Private Endpoints | count per service | Target PrivateLink endpoint cost |
| DNS Zones | count, record count | Target DNS hosting cost |

## 07 - Databases

| Field | What It Is | Why SA Needs It |
|-------|-----------|-----------------|
| SQL `sku.name` / `sku.tier` | GP_Gen5_4 / BC_Gen5_8 | Maps to RDS instance class |
| SQL `maxSizeBytes` | Max database size | Storage allocation on target |
| SQL HA / geo-replication | High availability config | Multi-AZ / read replica cost |
| PostgreSQL `sku.name` | Standard_D4s_v3 | Maps to target DB instance |
| PostgreSQL `storage.storageSizeGb` | Allocated storage | Target storage cost |
| Cosmos DB `consistencyPolicy` | Consistency level | DynamoDB consistency mapping |
| Redis `sku.name` + `sku.capacity` | C1, P2, E10, etc. | Maps to ElastiCache node type |
| Elastic Pools | Shared DTU/vCore pool | May not have direct target equivalent |

## 08 - App Services

| Field | What It Is | Why SA Needs It |
|-------|-----------|-----------------|
| Plan `sku.name` | B1, S1, P1v3, I1v2 | Maps to target platform tier |
| Plan `sku.capacity` | Number of instances | Auto-scale baseline |
| Autoscale rules | Min/max/scale triggers | ASG policy on target |
| `kind` | app, linux, functionapp | Container vs managed platform decision |

## 09 - Containers

| Field | What It Is | Why SA Needs It |
|-------|-----------|-----------------|
| AKS `kubernetesVersion` | K8s version | Target cluster version compatibility |
| Node pool `vmSize` | Worker node VM size | Target node instance type |
| Node pool `count` + `minCount`/`maxCount` | Current + autoscale range | Target node group sizing |
| ACR `sku.name` | Basic, Standard, Premium | Target registry tier/cost |

## Metrics (Section 5)

| Metric | What It Tells SA |
|--------|-----------------|
| CPU Avg (30-90 days) | Right-size: if avg < 20%, downsize on target |
| CPU Max | Peak requirement: must handle without throttling |
| Memory Avg | Choose memory-optimized vs general-purpose |
| Disk IOPS (actual) | May need lower tier than provisioned |
| Network In/Out (bytes) | Data transfer cost estimation |
| Storage Transactions | Request pricing on target (S3, etc.) |
| Storage Egress | Outbound data transfer cost |

### Right-Sizing Guide

| Azure CPU Avg | Recommendation |
|---------------|----------------|
| < 10% | Over-provisioned. Downsize 2 levels on target |
| 10-30% | Slightly over. Downsize 1 level |
| 30-60% | Right-sized. Map 1:1 |
| 60-80% | Well utilized. Map 1:1 or slight upsize |
| > 80% | Under-provisioned. Upsize on target |

## 14 - Cost Data

| File | What SA Uses It For |
|------|---------------------|
| `cost-by-service.json` | Identify top cost drivers |
| `cost-by-resource.json` | Per-resource baseline cost |
| `cost-by-meter.json` | Understand what you're charged for (compute-hours, GB, requests) |
| `cost-by-location.json` | Regional cost distribution |
| `daily-cost-trend.json` | Spot anomalies / spikes |
| `reservations.json` | Existing commitments (factor into migration timeline) |
| `pricesheet.json` | Unit rates for comparison |
| `marketplace.json` | 3rd party licensing costs (carry over or replace?) |

## 15 - Resource Graph

| Query | What SA Gets |
|-------|---|
| `15-resource-graph-all.json` | Every resource with full properties in one file |
| `15-rg-vms-detail.json` | VMs with licenseType (BYOL decisions) |
| `15-rg-disks-detail.json` | All disks with perf config in one view |
| `15-rg-networking.json` | Complete network topology |

---

## Workflow for SA

1. Start with `14-cost-by-service.json` → understand where money goes
2. Open `15-rg-vms-detail.json` → map every VM to target instance type
3. Check `metrics/vm/` → right-size based on actual usage
4. Open `03-disks.json` → map IOPS/throughput to target storage
5. Review `06-*.json` → design target network architecture
6. Check `14-cost-by-resource.json` → get per-resource baseline
7. Use target cloud pricing calculator with mapped specs
8. Calculate 3-year TCO with commitment pricing (RI/SP)
