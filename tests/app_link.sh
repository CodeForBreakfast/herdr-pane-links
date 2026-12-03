#!/usr/bin/env bash
# Opens app pane links with a stand-in herdr-app on PATH that records what it
# was asked to do, so no Herdr window is needed or touched.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SCRATCH=$(mktemp -d)
trap 'rm -rf "$SCRATCH"' EXIT

mkdir "$SCRATCH/bin"
cat >"$SCRATCH/bin/herdr-app" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$@" >"$SCRATCH/asked"
EOF
chmod +x "$SCRATCH/bin/herdr-app"
export PATH=$SCRATCH/bin:$PATH

fail() { echo "FAIL: $*" >&2; exit 1; }

focuses_terminal() {
  local url=$1 address=$2
  rm -f "$SCRATCH/asked"
  python3 -B "$ROOT/open_app_link.py" "$url" || fail "$url exited $?"
  [ "$(cat "$SCRATCH/asked")" = "$(printf '%s\n' do pane.focus --terminal "$address")" ] ||
    fail "$url asked herdr-app for: $(tr '\n' ' ' <"$SCRATCH/asked")"
}

refuses() {
  local url=$1
  rm -f "$SCRATCH/asked"
  if python3 -B "$ROOT/open_app_link.py" "$url" 2>"$SCRATCH/stderr"; then fail "$url was accepted"; fi
  grep -q 'not an app pane link' "$SCRATCH/stderr" || fail "$url gave no reason: $(cat "$SCRATCH/stderr")"
  [ ! -e "$SCRATCH/asked" ] || fail "$url still ran herdr-app"
}

echo "a link to a terminal on this computer focuses it"
focuses_terminal "herdr-pane://app/t7" t7

echo "a link to a terminal whose id has letters focuses it"
focuses_terminal "herdr-pane://app/t1b" t1b
focuses_terminal "herdr-pane://app/vps/t14w" vps/t14w

echo "a link to a terminal on another machine focuses it"
focuses_terminal "herdr-pane://app/vps/t7" vps/t7

echo "a percent-encoded address is decoded"
focuses_terminal "herdr-pane://app/my%20box/t7" "my box/t7"

echo "a link that is not an app pane link runs nothing"
refuses "herdr-pane://app/"
refuses "herdr-pane://elsewhere/t7"
refuses "https://herdr.invalid/pane/w1:p1"

echo "an address that is not a terminal address runs nothing, however it is encoded"
refuses "herdr-pane://app/--help"
refuses "herdr-pane://app/%2D%2Dhelp"
refuses "herdr-pane://app/vps%2Fextra%2Ft7"
refuses "herdr-pane://app/vps/t7%0A"
refuses "herdr-pane://app/-vps/t7"
refuses "herdr-pane://app/notaterminal"
refuses "herdr-pane://app/tab"

echo "a failure to focus is the handler's failure"
printf '#!/usr/bin/env bash\necho "no Herdr window" >&2\nexit 1\n' >"$SCRATCH/bin/herdr-app"
if python3 -B "$ROOT/open_app_link.py" "herdr-pane://app/t7" 2>/dev/null; then
  fail "the handler succeeded although herdr-app failed"
fi

echo "PASS"
