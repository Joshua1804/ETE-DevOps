source "$(dirname "$0")/lib.sh"; clear
run "kubectl -n catsdogs get deployments -o wide"
run "kubectl -n catsdogs get pods -o wide -l app=catsdogs"
run "kubectl -n catsdogs get svc catsdogs"
run "kubectl -n catsdogs get deploy catsdogs -o jsonpath='{.spec.replicas} replicas, resources: {.spec.template.spec.containers[0].resources}{\"\\n\"}'"
done_marker q1a-1
