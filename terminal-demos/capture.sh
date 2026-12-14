#!/bin/bash
# usage: capture.sh <name>   (runs terminal-demos/<name>.sh in a NEW Terminal window and screenshots that window)
set -e; cd "$(dirname "$0")"; N=$1; M=$(echo $N | sed -E 's/^(q[0-9][ab]-[0-9]).*/\1/')
rm -f /tmp/ete-done-$M
ID=$(osascript <<OSA
tell application "Terminal"
  set t to do script "cd '$PWD' && bash ./$N.sh"
  delay 1
  set w to first window whose tabs contains t
  set bounds of w to {40, 40, 1480, 900}
  return id of w
end tell
OSA
)
for i in $(seq 1 ${2:-90}); do [ -f /tmp/ete-done-$M ] && break; sleep 2; done
sleep 2; mkdir -p ../screenshots
screencapture -x -o -l $ID ../screenshots/terminal-$N.png && sips -c ${CROP:-1500} 2880 --cropOffset 0 0 ../screenshots/terminal-$N.png >/dev/null && echo captured terminal-$N.png window $ID
osascript -e "tell application \"Terminal\" to close (first window whose id is $ID)" >/dev/null 2>&1 || true
