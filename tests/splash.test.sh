#!/bin/bash
# What plymouth-quit.service does with each login screen: only a boot that starts
# Plasma Login keeps the splash; every other one gets Plymouth's own quit.
set -u
script=$(dirname "$0")/../plasma-login-manager-theme-biglinux/usr/lib/biglinux/plasma-login-splash-quit
# next to the test, not in /tmp: that may be mounted noexec
tmp=$(mktemp -d "$(dirname "$(realpath "$0")")/.splash.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
fail=0

cat >"$tmp/systemctl" <<'STUB'
#!/bin/sh
if [ "$1" = list-jobs ]; then
	[ -z "$JOB" ] || echo "210 $JOB start waiting"
	exit 0
fi
echo "systemctl $*" >>"$LOG"
exit "${START_RC:-0}"
STUB
cat >"$tmp/plymouth" <<'STUB'
#!/bin/sh
echo "plymouth $*" >>"$LOG"
[ "$1" != deactivate ] || exit "${DEACTIVATE_RC:-0}"
STUB
chmod +x "$tmp/systemctl" "$tmp/plymouth"
# The script sees only the stubs and the tools it uses, never the real ones.
ln -s "$(command -v grep)" "$tmp/grep"

check() { # name, queued job, deactivate status, start status, expected calls
	: >"$tmp/log"
	PATH="$tmp" LOG="$tmp/log" JOB=$2 DEACTIVATE_RC=$3 START_RC=$4 /bin/sh "$script"
	local got
	got=$(paste -sd';' "$tmp/log")
	if [[ $got == "$5" ]]; then
		echo "ok   $1"
	else
		echo "FAIL $1: $got"
		fail=1
	fi
}

start='systemctl start --no-block biglinux-plasma-login-splash.service'
check 'Plasma Login' plasmalogin.service 0 0 "plymouth deactivate;$start"
check 'SDDM' sddm.service 0 0 'plymouth quit'
check 'GDM failed and pulled plymouth-quit' '' 0 0 'plymouth quit'
check 'greetd' greetd.service 0 0 'plymouth quit'
check 'no login screen' '' 0 0 'plymouth quit'
check 'splash cannot be deactivated' plasmalogin.service 1 0 'plymouth deactivate;plymouth quit'
check 'handoff unit fails to start' plasmalogin.service 0 1 "plymouth deactivate;$start;plymouth quit"
exit "$fail"
