source "$(dirname "$0")/lib.sh"; clear
command kubectl --context docker-desktop -n monitoring port-forward svc/prometheus 19090:9090 >/dev/null 2>&1 & P1=$!
command kubectl --context docker-desktop -n monitoring port-forward svc/alertmanager 19093:9093 >/dev/null 2>&1 & P2=$!
sleep 3
REPL=$(command kubectl --context docker-desktop -n catsdogs get deploy catsdogs -o jsonpath='{.spec.replicas}')
run "kubectl -n catsdogs scale deployment catsdogs --replicas=0    # simulate outage"
echo "(waiting 90s for Prometheus to evaluate the alert rule...)"; sleep 90
run "kubectl -n catsdogs get pods"
run "curl -s localhost:19090/api/v1/alerts | python3 -c \"import json,sys;[print(a['labels']['alertname'],a['labels']['severity'],a['state'],'since',a['activeAt'][11:19]) for a in json.load(sys.stdin)['data']['alerts']]\""
run "curl -s localhost:19093/api/v2/alerts | python3 -c \"import json,sys;[print('Alertmanager:',a['labels']['alertname'],'->',a['status']['state'],'receivers',[r['name'] for r in a['receivers']]) for a in json.load(sys.stdin)]\""
run "kubectl -n monitoring logs deploy/webhook-logger | tail -3"
run "kubectl -n catsdogs scale deployment catsdogs --replicas=$REPL    # recover"
disown $P1 $P2; kill $P1 $P2
done_marker q2b-2
