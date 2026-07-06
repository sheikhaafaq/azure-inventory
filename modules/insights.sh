#!/bin/bash
# Module: insights.sh — Waste detection, right-sizing, tagging audit, Advisor

collect_insights() {
  log_section "16/15" "Insights & Recommendations..."

  # ─── Azure Advisor (Microsoft's own recommendations) ───────────
  run_az "$OUTPUT_DIR/16-advisor-recommendations.json" "az advisor recommendation list -o json"
  echo "  → Advisor recommendations exported"

  # ─── Orphaned / Idle Resources (Waste) ─────────────────────────
  echo "  Detecting waste..."

  # Unattached disks (paying for storage but nobody using it)
  run_az "$OUTPUT_DIR/16-orphaned-disks.json" \
    "az disk list --query \"[?diskState=='Unattached'].{Name:name, RG:resourceGroup, SizeGB:diskSizeGb, SKU:sku.name, Location:location}\" -o json"

  # Stopped VMs (not deallocated — still charged for compute!)
  run_az "$OUTPUT_DIR/16-stopped-vms-billing.json" \
    "az vm list --show-details --query \"[?powerState=='VM stopped'].{Name:name, RG:resourceGroup, Size:hardwareProfile.vmSize, Location:location}\" -o json"

  # Deallocated VMs (no compute charge but disk/IP charges remain)
  run_az "$OUTPUT_DIR/16-deallocated-vms.json" \
    "az vm list --show-details --query \"[?powerState=='VM deallocated'].{Name:name, RG:resourceGroup, Size:hardwareProfile.vmSize, Location:location}\" -o json"

  # Unused Public IPs (allocated but not attached to anything)
  run_az "$OUTPUT_DIR/16-unused-public-ips.json" \
    "az network public-ip list --query \"[?ipConfiguration==null].{Name:name, RG:resourceGroup, IP:ipAddress, SKU:sku.name, Location:location}\" -o json"

  # Old snapshots (90+ days — likely forgotten)
  local NINETY_DAYS_AGO=$(date -v-90d +%Y-%m-%dT00:00:00Z 2>/dev/null || date -d '90 days ago' +%Y-%m-%dT00:00:00Z)
  run_az "$OUTPUT_DIR/16-old-snapshots.json" \
    "az snapshot list --query \"[?timeCreated<'$NINETY_DAYS_AGO'].{Name:name, RG:resourceGroup, SizeGB:diskSizeGb, Created:timeCreated}\" -o json"

  # Unassociated NSGs (not attached to any subnet or NIC)
  run_az "$OUTPUT_DIR/16-unassociated-nsgs.json" \
    "az network nsg list --query \"[?subnets==null && networkInterfaces==null].{Name:name, RG:resourceGroup}\" -o json"

  # Empty resource groups (no resources inside)
  echo "[]" > "$OUTPUT_DIR/16-empty-resource-groups.json"
  for RG in $(az group list --query "[].name" -o tsv 2>/dev/null); do
    COUNT=$(az resource list --resource-group "$RG" --query "length([])" -o tsv 2>/dev/null)
    if [ "${COUNT:-0}" -eq "0" ]; then
      echo "{\"name\":\"$RG\"}" >> "$OUTPUT_DIR/16-empty-resource-groups.json"
    fi
  done

  echo "  → Waste detection exported"

  # ─── Tagging Compliance Audit ──────────────────────────────────
  echo "  Auditing tags..."

  # Resources with NO tags at all
  run_az "$OUTPUT_DIR/16-untagged-resources.json" \
    "az resource list --query \"[?tags==null || tags==\`{}\`].{Name:name, Type:type, RG:resourceGroup, Location:location}\" -o json"

  # Tag summary (what tags exist and how many resources have them)
  az resource list --query "[].tags" -o json 2>/dev/null | python3 -c "
import json, sys
from collections import Counter
try:
    tags_list = json.load(sys.stdin)
    key_counts = Counter()
    for tags in tags_list:
        if tags:
            for key in tags.keys():
                key_counts[key] += 1
    total = len(tags_list)
    result = {
        'total_resources': total,
        'resources_with_tags': sum(1 for t in tags_list if t),
        'resources_without_tags': sum(1 for t in tags_list if not t),
        'tag_keys': [{'key': k, 'count': v, 'coverage_pct': round(v/total*100,1)} for k, v in key_counts.most_common(50)]
    }
    print(json.dumps(result, indent=2))
except:
    print('{}')
" > "$OUTPUT_DIR/16-tag-summary.json" 2>/dev/null

  echo "  → Tagging audit exported"
}

collect_insights_metrics() {
  # ─── Right-Sizing Analysis ─────────────────────────────────────
  echo "  [5r] Right-sizing analysis..."

  # Analyze collected VM metrics and produce recommendations
  python3 -c "
import json, os, glob

OUTPUT_DIR = '$OUTPUT_DIR'
metrics_dir = os.path.join(OUTPUT_DIR, 'metrics', 'vm')
recommendations = []

if os.path.isdir(metrics_dir):
    # Find all CPU metric files
    cpu_files = glob.glob(os.path.join(metrics_dir, '*_cpu_last30d.json'))

    for cpu_file in cpu_files:
        vm_name = os.path.basename(cpu_file).replace('_cpu_last30d.json', '')
        try:
            with open(cpu_file) as f:
                data = json.load(f)

            timeseries = data.get('value', [{}])[0].get('timeseries', [])
            if not timeseries:
                continue

            points = timeseries[0].get('data', [])
            averages = [p['average'] for p in points if p.get('average') is not None]
            maximums = [p['maximum'] for p in points if p.get('maximum') is not None]

            if not averages:
                continue

            avg_cpu = sum(averages) / len(averages)
            max_cpu = max(maximums) if maximums else 0
            days_collected = len(averages)

            rec = {
                'vm_name': vm_name,
                'cpu_avg_pct': round(avg_cpu, 1),
                'cpu_max_pct': round(max_cpu, 1),
                'days_analyzed': days_collected,
                'recommendation': '',
                'action': ''
            }

            if avg_cpu < 5:
                rec['recommendation'] = 'IDLE - Consider shutting down or deleting'
                rec['action'] = 'shutdown_or_delete'
            elif avg_cpu < 15:
                rec['recommendation'] = 'OVERSIZED - Downsize by 2 levels'
                rec['action'] = 'downsize_2x'
            elif avg_cpu < 30:
                rec['recommendation'] = 'SLIGHTLY OVERSIZED - Downsize by 1 level'
                rec['action'] = 'downsize_1x'
            elif avg_cpu < 70:
                rec['recommendation'] = 'RIGHT-SIZED - Map 1:1 to target'
                rec['action'] = 'map_1to1'
            elif avg_cpu < 85:
                rec['recommendation'] = 'WELL UTILIZED - Map 1:1 or slight upsize'
                rec['action'] = 'map_1to1_or_upsize'
            else:
                rec['recommendation'] = 'UNDERSIZED - Upsize on target'
                rec['action'] = 'upsize'

            recommendations.append(rec)
        except Exception:
            continue

output = {
    'total_vms_analyzed': len(recommendations),
    'summary': {
        'idle': len([r for r in recommendations if r['action'] == 'shutdown_or_delete']),
        'oversized': len([r for r in recommendations if 'downsize' in r['action']]),
        'right_sized': len([r for r in recommendations if r['action'] == 'map_1to1']),
        'undersized': len([r for r in recommendations if r['action'] == 'upsize']),
    },
    'recommendations': sorted(recommendations, key=lambda x: x['cpu_avg_pct'])
}

with open(os.path.join(OUTPUT_DIR, '16-rightsizing-recommendations.json'), 'w') as f:
    json.dump(output, f, indent=2)

print(f'    → {len(recommendations)} VMs analyzed for right-sizing')
" 2>/dev/null || echo "    → Right-sizing analysis requires python3 + collected metrics"
}
