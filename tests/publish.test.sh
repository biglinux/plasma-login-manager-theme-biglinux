#!/bin/bash
# plasma-login-publish against hostile messages: only a PPM with a valid header
# and exact size reaches the greeter's directory, in the slot of the UID the
# socket's instance name carries, and the answer comes only once it is stored.
# Runs without root in a bwrap jail, with setpriv and getent replaced (the
# identity change itself is setpriv's). Run: bash tests/publish.test.sh
# No pipefail: the publisher stops reading a message it refuses, and the
# writer of that message then dies of SIGPIPE, which is expected here.
set -eu

repo=$(cd "${BASH_SOURCE[0]%/*}/.." && pwd)
publish=$repo/plasma-login-manager-theme-biglinux/usr/lib/biglinux/plasma-login-publish
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
mkdir -p "$root/bin" "$root/greeter"
uid=$(id -u)
printf '#!/bin/bash\n[[ ${@: -1} == %s ]] && printf "ana:x:%s:%s::/home/ana:/bin/bash\\n"\n' "$uid" "$uid" "$(id -g)" >"$root/bin/getent"
cat >"$root/bin/setpriv" <<'STUB'
#!/bin/bash
while [[ $1 == --?* ]]; do shift; done
[[ $1 == -- ]] && shift
exec "$@"
STUB
chmod +x "$root/bin/getent" "$root/bin/setpriv"
slot=$root/greeter/biglinux-wallpapers/$uid
failures=0

# publish INSTANCE < MESSAGE: prints the answer the client would get.
publish() {
    bwrap --ro-bind / / --dev /dev --tmpfs /tmp --tmpfs /var/lib --bind "$root/greeter" /var/lib/plasmalogin \
        --ro-bind "$root/bin" /tmp/stub --ro-bind "$publish" /tmp/publish --unshare-all --die-with-parent \
        env -u TMPDIR PATH=/tmp/stub:/usr/bin /tmp/publish "$1" || true
}
check() {
    if [[ $2 == "$3" ]]; then
        printf 'ok   %s\n' "$1"
    else
        printf 'FAIL %s: %s, expected %s\n' "$1" "$2" "$3"
        failures=$((failures + 1))
    fi
}
# expect NAME WANT: sends stdin as the message from this UID.
expect() {
    local answer got=absent
    rm -f -- "$slot.ppm"
    answer=$(publish "0-1-2_3-$uid")
    [[ -f $slot.ppm ]] && got=published
    check "$1" "$got" "$2"
    check "$1: answered" "$answer" published
}

{ printf 0; printf 'P6\n2 1\n255\n'; printf 'abcdef'; } | expect "valid PPM" published
check "numlock off" "$(<"$slot.numlock")" 0
{ printf 1; printf 'P6\n2 1\n255\n'; printf 'abcdef'; } | expect "valid PPM, numlock on" published
check "numlock on" "$(<"$slot.numlock")" 1
printf 0 | expect "no wallpaper" absent
{ printf 0; printf 'P6\n2 1\n255\n'; printf 'abcde'; } | expect "one byte short" absent
{ printf 0; printf 'P6\n2 1\n255\n'; printf 'abcdefg'; } | expect "one byte long" absent
{ printf 0; printf 'P6\n3841 1\n255\n'; } | expect "too wide" absent
{ printf 0; printf 'P6\n2 1\n65535\n'; } | expect "16-bit maxval" absent
{ printf 0; printf '<svg xmlns="http://www.w3.org/2000/svg"/>\n'; } | expect "not a PPM" absent
{ printf 0; printf 'P6\n2 1\n2\0 55\n'; printf 'abcde'; } | expect "NUL in the header" absent
{ printf 0; printf 'P6\n3840 2160\n255\n'; head -c 40000000 /dev/zero; } | expect "larger than the cap" absent

for instance in "0-1-2_3-$((uid + 1))" "0-1-2_3-999" "0-1-unknown" "0-1-2_3-0$uid" ""; do
    rm -rf -- "$root/greeter/biglinux-wallpapers"
    answer=$({ printf 0; printf 'P6\n2 1\n255\n'; printf 'abcdef'; } | publish "$instance")
    stored=$(find "$root/greeter" -type f | wc -l)
    check "instance '$instance' refused" "$answer $stored" " 0"
done

((failures == 0))
