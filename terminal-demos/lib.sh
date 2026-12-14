# helper: print the command like a shell prompt, then run it
export KUBECONFIG_CTX=docker-desktop
run(){ printf '\n\033[1;32m$\033[0m \033[1m%s\033[0m\n' "$*"; eval "$*"; }
kubectl(){ command kubectl --context docker-desktop "$@"; }
done_marker(){ touch "/tmp/ete-done-$1"; }
