source "$(dirname "$0")/lib.sh"; clear
command kubectl --context docker-desktop -n monitoring port-forward svc/prometheus 19090:9090 >/dev/null 2>&1 & P1=$!
sleep 3
run "kubectl -n monitoring get pods"
run "curl -s localhost:19090/api/v1/targets | python3 -c \"import json,sys;[print(t['labels']['job'].ljust(14),t['scrapeUrl'].ljust(36),t['health']) for t in json.load(sys.stdin)['data']['activeTargets']]\""
run "curl -s localhost:19090/api/v1/rules | python3 -c \"import json,sys;[print(r['name'].ljust(20),r['state'].ljust(9),r['query'][:70]) for g in json.load(sys.stdin)['data']['groups'] for r in g['rules']]\""
run "curl -s --data-urlencode 'query=count(up{job=\"catsdogs\"}==1)' localhost:19090/api/v1/query | python3 -c \"import json,sys;print('healthy catsdogs pods:',json.load(sys.stdin)['data']['result'][0]['value'][1])\""
disown $P1; kill $P1
done_marker q2b-1
