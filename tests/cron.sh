#!/bin/sh
# Extract only the filter, never the interactive installer.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed -n '/^migrate_crontab() {$/,/^}$/p' hardening.ksh >"$tmp/functions"
# shellcheck disable=SC1091
. "$tmp/functions"
cat >"$tmp/custom" <<'TABLE'
# anacron
0 3 * * * /usr/local/sbin/anacron -ds && report
@reboot /usr/local/sbin/anacron -f
0 2 * * * /bin/sh /etc/daily && report
0 3 * * * echo /etc/weekly
TABLE
cat >"$tmp/owned" <<'TABLE'
@reboot /usr/local/sbin/anacron -ds
15 2 * * * /usr/local/sbin/anacron -ds
TABLE
cat "$tmp/custom" "$tmp/owned" >"$tmp/input"
printf '%s\n' '0 1 * * * /bin/sh /etc/monthly' >>"$tmp/input"
cat "$tmp/custom" >"$tmp/expected"
printf '%s\n' '# disabled in favour of anacron: 0 1 * * * /bin/sh /etc/monthly' >>"$tmp/expected"
cat "$tmp/owned" >>"$tmp/expected"
migrate_crontab "$tmp/input" >"$tmp/out" 2>"$tmp/warn"
cmp "$tmp/out" "$tmp/expected"
test "$(grep -c 'Custom cron entry' "$tmp/warn")" = 4
migrate_crontab "$tmp/out" >"$tmp/again" 2>"$tmp/warn"
cmp "$tmp/out" "$tmp/again"
