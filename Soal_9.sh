#!/bin/sh
# Soal 9 - Shigeru: repair the back-path sabotage (break_routing.sh).
#
# break_routing.sh plants four faults; all four must go or the node still fails:
#   1. ip_forward set to 0                       -> nothing transits
#   2. default route repointed at Makoto (.154)  -> upstream goes the wrong way
#   3. blackhole route for 192.221.4.72/29       -> Cage LAN unreachable
#   4. ip rule iif eth0 lookup 100, table 100 =
#      unreachable default                       -> anything arriving from the
#                                                   Monolith LAN is dropped before
#                                                   the main table is even consulted
#
# Idempotent: every removal tolerates "not there", and the routes are rebuilt
# with `ip route replace` by 03-Shigeru.sh at the end.
set -u

LANIF=eth0
UPIF=eth1
UPGW=192.221.4.121      # Gendo's side of the Gendo-Shigeru link

# 1. forwarding
echo 1 > /proc/sys/net/ipv4/ip_forward 2>/dev/null || sysctl -w net.ipv4.ip_forward=1 >/dev/null

# 4. policy rule + its table (do this before touching routes)
ip rule del iif "$LANIF" lookup 100 priority 90 2>/dev/null
ip rule del iif "$LANIF" lookup 100 2>/dev/null
ip route flush table 100 2>/dev/null

# 3. blackhole
ip route del blackhole 192.221.4.72/29 2>/dev/null

# 2. default route back to Gendo
ip route replace default via "$UPGW" dev "$UPIF"

# rebuild the rest of the table (idempotent, soal 3 script)
[ -f /root/03-Shigeru.sh ] && /bin/sh /root/03-Shigeru.sh

echo "== ip_forward =="
cat /proc/sys/net/ipv4/ip_forward
echo "== ip rule =="
ip rule show
echo "== routes =="
ip route
