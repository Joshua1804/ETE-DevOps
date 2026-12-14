source "$(dirname "$0")/lib.sh"; clear
run "kubectl -n catsdogs scale deployment catsdogs --replicas=4"
run "kubectl -n catsdogs rollout status deployment/catsdogs --timeout=120s"
run "kubectl -n catsdogs get deployments"
run "kubectl -n catsdogs get pods -l app=catsdogs"
done_marker q1a-2
