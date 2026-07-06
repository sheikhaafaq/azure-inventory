#!/bin/bash
# Module: networking.sh — VNets, LBs, Gateways, DNS, CDN

collect_networking() {
  log_section "6/15" "Networking..."

  run_az "$OUTPUT_DIR/06-vnets.json" "az network vnet list -o json" || \
    run_az "$OUTPUT_DIR/06-vnets.json" "az resource list --resource-type 'Microsoft.Network/virtualNetworks' -o json"

  # Subnets per VNet
  az network vnet list --query "[].{name:name,rg:resourceGroup}" -o tsv 2>/dev/null | while IFS=$'\t' read -r VNET_NAME VNET_RG; do
    [ -z "$VNET_NAME" ] && continue
    run_az "$OUTPUT_DIR/06-subnets-${VNET_NAME}.json" \
      "az network vnet subnet list --resource-group '$VNET_RG' --vnet-name '$VNET_NAME' -o json"
  done

  run_az "$OUTPUT_DIR/06-nsgs.json" "az network nsg list -o json"
  run_az "$OUTPUT_DIR/06-public-ips.json" "az network public-ip list -o json"
  run_az "$OUTPUT_DIR/06-load-balancers.json" "az network lb list -o json"
  run_az "$OUTPUT_DIR/06-app-gateways.json" "az network application-gateway list -o json"
  run_az "$OUTPUT_DIR/06-vpn-gateways.json" "az resource list --resource-type 'Microsoft.Network/virtualNetworkGateways' -o json"
  run_az "$OUTPUT_DIR/06-expressroute.json" "az network express-route list -o json"
  run_az "$OUTPUT_DIR/06-nat-gateways.json" "az network nat gateway list -o json"
  run_az "$OUTPUT_DIR/06-private-endpoints.json" "az network private-endpoint list -o json"
  run_az "$OUTPUT_DIR/06-dns-public.json" "az network dns zone list -o json"
  run_az "$OUTPUT_DIR/06-dns-private.json" "az network private-dns zone list -o json"
  run_az "$OUTPUT_DIR/06-cdn.json" "az cdn profile list -o json"
  run_az "$OUTPUT_DIR/06-frontdoor.json" "az afd profile list -o json"

  # Peerings
  echo "[]" > "$OUTPUT_DIR/06-peerings.json"
  az network vnet list --query "[].{name:name,rg:resourceGroup}" -o tsv 2>/dev/null | while IFS=$'\t' read -r VNET_NAME VNET_RG; do
    [ -z "$VNET_NAME" ] && continue
    az network vnet peering list --resource-group "$VNET_RG" --vnet-name "$VNET_NAME" \
      -o json >> "$OUTPUT_DIR/06-peerings.json" 2>/dev/null
  done

  # Additional networking services
  run_az "$OUTPUT_DIR/06-ddos-protection.json" "az network ddos-protection list -o json"
  run_az "$OUTPUT_DIR/06-traffic-manager.json" "az network traffic-manager profile list -o json"
  run_az "$OUTPUT_DIR/06-bastion.json" "az network bastion list -o json"
  run_az "$OUTPUT_DIR/06-network-watcher.json" "az network watcher list -o json"

  echo "  → Networking exported"

  # ─── Dependency Mapping ─────────────────────────────────────────
  echo "  Mapping dependencies..."

  # All NICs (shows VM → Subnet → NSG → IP relationships)
  run_az "$OUTPUT_DIR/06-network-interfaces.json" "az network nic list -o json"

  # Resource Graph: VM → NIC → Subnet → VNet mapping
  run_az "$OUTPUT_DIR/06-vm-network-map.json" \
    "az graph query -q 'Resources | where type == \"microsoft.network/networkinterfaces\" | extend vm = properties.virtualMachine.id, subnet = properties.ipConfigurations[0].properties.subnet.id, privateIP = properties.ipConfigurations[0].properties.privateIPAddress, nsg = properties.networkSecurityGroup.id | project name, vm, subnet, privateIP, nsg, resourceGroup' --first 1000 -o json"

  echo "  → Dependencies mapped"
}

collect_networking_metrics() {
  echo "  [5i] Load Balancers..."
  mkdir -p "$OUTPUT_DIR/metrics/lb"
  for ID in $(az network lb list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "VipAvailability" "$OUTPUT_DIR/metrics/lb/${N}_availability"
    collect_metric "$ID" "ByteCount" "$OUTPUT_DIR/metrics/lb/${N}_bytes" "P1D" "Total"
  done

  echo "  [5j] App Gateways..."
  mkdir -p "$OUTPUT_DIR/metrics/appgw"
  for ID in $(az network application-gateway list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "CpuUtilization" "$OUTPUT_DIR/metrics/appgw/${N}_cpu"
    collect_metric "$ID" "Throughput" "$OUTPUT_DIR/metrics/appgw/${N}_throughput"
    collect_metric "$ID" "TotalRequests" "$OUTPUT_DIR/metrics/appgw/${N}_requests" "P1D" "Total"
  done

  echo "  [5p] NAT Gateways..."
  mkdir -p "$OUTPUT_DIR/metrics/natgw"
  for ID in $(az network nat gateway list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "ByteCount" "$OUTPUT_DIR/metrics/natgw/${N}_bytes" "P1D" "Total"
    collect_metric "$ID" "SNATConnectionCount" "$OUTPUT_DIR/metrics/natgw/${N}_connections" "P1D" "Total"
  done

  echo "  [5q] VPN Gateways..."
  mkdir -p "$OUTPUT_DIR/metrics/vpn"
  for ID in $(az resource list --resource-type "Microsoft.Network/virtualNetworkGateways" --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "AverageBandwidth" "$OUTPUT_DIR/metrics/vpn/${N}_bandwidth"
    collect_metric "$ID" "TunnelIngressBytes" "$OUTPUT_DIR/metrics/vpn/${N}_tunnel_in" "P1D" "Total"
    collect_metric "$ID" "TunnelEgressBytes" "$OUTPUT_DIR/metrics/vpn/${N}_tunnel_out" "P1D" "Total"
  done
}
