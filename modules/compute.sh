#!/bin/bash
# Module: compute.sh — VMs, VMSS, Disks

collect_compute() {
  log_section "2/15" "Compute - Virtual Machines..."
  run_az "$OUTPUT_DIR/02-vms-full.json" "az vm list --show-details -o json"
  run_az "$OUTPUT_DIR/02-vmss.json" "az vmss list -o json"

  for VM_ID in $(az vm list --query "[].id" -o tsv 2>/dev/null); do
    VM_NAME=$(basename "$VM_ID")
    run_az "$OUTPUT_DIR/02-vm-${VM_NAME}.json" "az vm show --ids '$VM_ID' -o json"
  done
  echo "  → VMs exported"

  log_section "3/15" "Managed Disks..."
  run_az "$OUTPUT_DIR/03-disks.json" "az disk list -o json"
  echo "  → Disks exported"

  # Additional compute services
  run_az "$OUTPUT_DIR/02-batch-accounts.json" "az batch account list -o json"
  run_az "$OUTPUT_DIR/02-spring-apps.json" "az spring list -o json"
  run_az "$OUTPUT_DIR/02-service-fabric.json" "az sf cluster list -o json"
}

collect_compute_metrics() {
  echo "  [5a] VMs..."
  mkdir -p "$OUTPUT_DIR/metrics/vm"
  for VM_ID in $(az vm list --query "[].id" -o tsv 2>/dev/null); do
    VM=$(basename "$VM_ID")
    collect_metric "$VM_ID" "Percentage CPU" "$OUTPUT_DIR/metrics/vm/${VM}_cpu"
    collect_metric "$VM_ID" "Available Memory Bytes" "$OUTPUT_DIR/metrics/vm/${VM}_memory"
    collect_metric "$VM_ID" "Disk Read Operations/Sec" "$OUTPUT_DIR/metrics/vm/${VM}_disk_read_iops"
    collect_metric "$VM_ID" "Disk Write Operations/Sec" "$OUTPUT_DIR/metrics/vm/${VM}_disk_write_iops"
    collect_metric "$VM_ID" "Network In Total" "$OUTPUT_DIR/metrics/vm/${VM}_net_in" "P1D" "Total"
    collect_metric "$VM_ID" "Network Out Total" "$OUTPUT_DIR/metrics/vm/${VM}_net_out" "P1D" "Total"
  done
}
