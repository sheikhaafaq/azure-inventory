#!/bin/bash
# Module: integration.sh — Service Bus, Event Hubs, Analytics, AI, IoT, Web

collect_integration() {
  log_section "10b/15" "Integration & Messaging..."
  run_az "$OUTPUT_DIR/10b-servicebus.json" "az servicebus namespace list -o json"
  run_az "$OUTPUT_DIR/10b-eventhubs.json" "az eventhubs namespace list -o json"
  run_az "$OUTPUT_DIR/10b-eventgrid-topics.json" "az eventgrid topic list -o json"
  run_az "$OUTPUT_DIR/10b-eventgrid-system-topics.json" "az eventgrid system-topic list -o json"
  run_az "$OUTPUT_DIR/10b-logic-apps.json" "az logic workflow list -o json"
  run_az "$OUTPUT_DIR/10b-api-management.json" "az apim list -o json"
  run_az "$OUTPUT_DIR/10b-data-factory.json" "az datafactory list -o json"
  echo "  → Integration exported"

  log_section "10c/15" "Analytics & Big Data..."
  run_az "$OUTPUT_DIR/10c-databricks.json" "az databricks workspace list -o json"
  run_az "$OUTPUT_DIR/10c-hdinsight.json" "az hdinsight list -o json"
  run_az "$OUTPUT_DIR/10c-synapse.json" "az synapse workspace list -o json"
  run_az "$OUTPUT_DIR/10c-stream-analytics.json" "az stream-analytics job list -o json"
  run_az "$OUTPUT_DIR/10c-data-explorer.json" "az kusto cluster list -o json"
  echo "  → Analytics exported"

  log_section "10d/15" "AI & ML..."
  run_az "$OUTPUT_DIR/10d-cognitive-services.json" "az cognitiveservices account list -o json"
  run_az "$OUTPUT_DIR/10d-ml-workspaces.json" "az ml workspace list -o json"
  run_az "$OUTPUT_DIR/10d-ai-search.json" "az search service list -o json"
  echo "  → AI/ML exported"

  log_section "10e/15" "IoT..."
  run_az "$OUTPUT_DIR/10e-iot-hubs.json" "az iot hub list -o json"
  run_az "$OUTPUT_DIR/10e-iot-dps.json" "az iot dps list -o json"
  echo "  → IoT exported"

  log_section "10g/15" "Web & Developer Services..."
  run_az "$OUTPUT_DIR/10g-static-web-apps.json" "az staticwebapp list -o json"
  run_az "$OUTPUT_DIR/10g-signalr.json" "az signalr list -o json"
  run_az "$OUTPUT_DIR/10g-web-pubsub.json" "az webpubsub list -o json"
  echo "  → Web services exported"

  # Additional services
  run_az "$OUTPUT_DIR/10h-communication-services.json" "az communication list -o json"
  run_az "$OUTPUT_DIR/10h-maps.json" "az maps account list -o json"
  run_az "$OUTPUT_DIR/10h-arc-servers.json" "az connectedmachine list -o json"
  run_az "$OUTPUT_DIR/10h-devtest-labs.json" "az lab list -o json"
}

collect_integration_metrics() {
  echo "  [5m] Event Hubs..."
  mkdir -p "$OUTPUT_DIR/metrics/eventhubs"
  for ID in $(az eventhubs namespace list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "CPU" "$OUTPUT_DIR/metrics/eventhubs/${N}_cpu"
    collect_metric "$ID" "IncomingMessages" "$OUTPUT_DIR/metrics/eventhubs/${N}_msg_in" "P1D" "Total"
    collect_metric "$ID" "IncomingBytes" "$OUTPUT_DIR/metrics/eventhubs/${N}_bytes_in" "P1D" "Total"
  done

  echo "  [5n] Service Bus..."
  mkdir -p "$OUTPUT_DIR/metrics/servicebus"
  for ID in $(az servicebus namespace list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "NamespaceCpuUsage" "$OUTPUT_DIR/metrics/servicebus/${N}_cpu"
    collect_metric "$ID" "NamespaceMemoryUsage" "$OUTPUT_DIR/metrics/servicebus/${N}_memory"
    collect_metric "$ID" "IncomingMessages" "$OUTPUT_DIR/metrics/servicebus/${N}_msg_in" "P1D" "Total"
  done

  echo "  [5o] API Management..."
  mkdir -p "$OUTPUT_DIR/metrics/apim"
  for ID in $(az apim list --query "[].id" -o tsv 2>/dev/null); do
    N=$(basename "$ID")
    collect_metric "$ID" "Capacity" "$OUTPUT_DIR/metrics/apim/${N}_capacity"
    collect_metric "$ID" "Requests" "$OUTPUT_DIR/metrics/apim/${N}_requests" "P1D" "Total"
  done
}
