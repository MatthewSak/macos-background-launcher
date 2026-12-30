#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
launcher="$root/run-background"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/macos-background-launcher.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
trap 'exit 1' HUP INT TERM
export HOME="$scratch"

/bin/sh -n "$launcher"
value=$("$launcher" -- /usr/bin/printf '%s' 'an argument with spaces')
[ "$value" = 'an argument with spaces' ]

exit_code=0
"$launcher" --disk-intensive -- /usr/bin/false || exit_code=$?
[ "$exit_code" -eq 1 ]

exit_code=0
"$launcher" 2> "$scratch/usage" || exit_code=$?
[ "$exit_code" -eq 64 ]
[ -s "$scratch/usage" ]

"$launcher" --serialize -- /bin/sh -c '
    printf "%s\n" "first job started"
    touch "$HOME/ready"
    sleep 2
    printf "%s\n" "first job finished"
' >> "$scratch/order" &
first_job=$!
for attempt in 1 2 3 4 5 6 7 8 9 10; do
    [ ! -f "$scratch/ready" ] || break
    sleep 0.1
done
[ -f "$scratch/ready" ]
"$launcher" --serialize -- /usr/bin/printf '%s\n' 'second job started' >> "$scratch/order"
wait "$first_job"
expected=$(printf '%s\n' 'first job started' 'first job finished' 'second job started')
[ "$(cat "$scratch/order")" = "$expected" ]
printf '%s\n' 'Smoke tests passed.'
