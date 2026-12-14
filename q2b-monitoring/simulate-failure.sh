#!/usr/bin/env bash
# Simulates (1) CPU saturation and (2) full outage, and prints alert state from Prometheus/Alertmanager/webhook.
set -u
K="kubectl --context docker-desktop"
alerts(){ curl -s localhost:9090/api/v1/alerts | python3 -c "
import json,sys
a=json.load(sys.stdin)['data']['alerts']
print('  prometheus alerts:', [(x['labels']['alertname'],x['labels'].get('pod',''),x['state']) for x in a] or 'none')"; }
q(){ curl -s --data-urlencode "query=$1" localhost:9090/api/v1/query | python3 -c "
import json,sys
for r in json.load(sys.stdin)['data']['result']: print('   ',r['metric'].get('pod',''),r['value'][1])"; }
echo "### Phase 0: baseline"; echo "  pods up:"; q 'up{job="catsdogs"}'; alerts
echo; echo "### Phase 1: CPU saturation (parallel /api/burn + traffic)"
# intermittent bursts (~70% duty cycle) so the app stays scrapeable while exceeding the CPU threshold
( for j in $(seq 1 90); do curl -s "localhost:8080/api/burn?ms=500" >/dev/null; sleep 0.2; done ) &
sleep 70; echo "  CPU cores per pod:"; q 'sum by (pod)(rate(process_cpu_seconds_total{job="catsdogs"}[30s]))'; alerts
wait
echo; echo "### Phase 2: outage -> scale deployment to 0"
$K -n catsdogs scale deploy/catsdogs --replicas=0
sleep 100; echo "  pods up:"; q 'up{job="catsdogs"}'; alerts
echo "  alertmanager:"; curl -s localhost:9093/api/v2/alerts | python3 -c "
import json,sys
for a in json.load(sys.stdin): print('   ',a['labels']['alertname'],a['labels']['severity'],a['status']['state'])"
echo "  webhook-logger (notification receiver):"; $K -n monitoring logs deploy/webhook-logger | tail -8
echo; echo "### Phase 3: recovery -> scale back to 4"
$K -n catsdogs scale deploy/catsdogs --replicas=4; $K -n catsdogs rollout status deploy/catsdogs --timeout=120s
sleep 60; alerts; echo "  webhook-logger after recovery:"; $K -n monitoring logs deploy/webhook-logger | tail -6
