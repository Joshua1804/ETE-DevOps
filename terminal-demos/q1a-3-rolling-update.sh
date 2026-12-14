source "$(dirname "$0")/lib.sh"; clear
run "kubectl -n catsdogs set image deployment/catsdogs catsdogs=catsdogs:2.0.0"
run "kubectl -n catsdogs annotate deployment catsdogs kubernetes.io/change-cause='rolling update to catsdogs:2.0.0' --overwrite"
run "kubectl -n catsdogs rollout status deployment/catsdogs --timeout=180s 2>&1 | tail -4"
run "kubectl -n catsdogs rollout history deployment/catsdogs"
run "kubectl -n catsdogs get deployments -o wide"
run "kubectl -n catsdogs get pods -l app=catsdogs"
command kubectl --context docker-desktop -n catsdogs port-forward svc/catsdogs 18080:80 >/dev/null 2>&1 & PF=$!; sleep 3
run "curl -s -w '\nHTTP %{http_code}\n' http://localhost:18080/api/info"
run "curl -s -o /dev/null -w 'GET / -> HTTP %{http_code}\n' http://localhost:18080/"
disown $PF; kill $PF
done_marker q1a-3
