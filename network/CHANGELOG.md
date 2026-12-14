# bifrost (Arista core) — change log

Manual EOS changes to the running config, newest first. `bifrost-arista-core.cfg`
is kept in sync with the switch; this log records **what changed and why**.

---

## 2026-12-14 — Et35/1 = garm's 40G card

**Why:** both of garm's onboard 10G ports stopped giving a link after a RAM swap (the cable and
Et13 are fine, the fault is on garm's board), so garm gets one of the ConnectX-3 40G cards I
already had planned for it. My words: "yes do what is neccesary".

**Changed:** Et35/1 described `garm-40g`, `speed forced 40gfull`, trunk with VLANs 20 and 50
tagged like Et13, portfast. It was empty before. Et13 is unchanged. Only one of the two may have
a cable in: garm's bridge has no spanning tree, so both at once could make a loop.

**How checked:** applied in session `et35-garm` with a 5-minute commit timer; the same ten ports
were connected before and after, fenrir and odyn answered ping. Then confirmed and `write memory`.
The link itself isn't tested yet, the card isn't in.

## 2026-11-10 — Et14 (fenrir) becomes a trunk like Et13

**Why:** Proxmox is installed on fenrir, so its 10G port moves to the same layout as garm's:
VLANs 20 and 50 tagged for the guests, fenrir's own address on `vmbr1.20`. My words: "go" (for
the switchover), after Claude laid out the steps.

**Changed:** Et14 `switchport mode trunk`, `switchport trunk allowed vlan 20,50`, access VLAN
removed; native VLAN left at 1 and not allowed, like Et13. Description and portfast unchanged.

**How checked:** fenrir got its new network file at the same time, with an 8-minute timer on
fenrir that would have put the old file back. Switch change in session `fenrir-trunk` with a
5-minute commit timer. After the switchover fenrir answered on 10.0.20.10 (ping, SSH, web page
on 8006), reached the gateway, and pinged garm over the direct cable (10.10.10.1). Et1, Et4,
Et6, Et12, Et13 and Et22 were still up. Then confirmed and `write memory`, and fenrir's timer
was cancelled.

## 2026-11-10 — Et14 = fenrir (VLAN 20 for the Proxmox install)

**Why:** fenrir, the second helheim node, is built and its BMC is on Et22. Its first 10G port
needs a VLAN 20 port for the Proxmox install, like garm's Et13 had before it became a trunk.
My words: "do eth14", then "make sure to include descriptions and changelog entry".

**Changed:** Et14 described `fenrir`, access VLAN 20, portfast. It was empty before (no link, no
MAC, no LLDP neighbour). Once Proxmox is on, it becomes a trunk (20, 50) like Et13.

**How checked:** applied in session `fenrir-et14` with a 5-minute commit timer; a second login
showed Et14 in VLAN 20 with its description, and Et1, Et4, Et6, Et12, Et13 and Et22 still up.
Then confirmed and `write memory`.

## 2026-11-04 — Et2, Et3 and Et10 become spare VLAN 20 ports (hella retired)

**Why:** hella is shut down for good and out of the helheim cluster (22:40), so its bond
(Et2 + Et3, Port-Channel1) and its management port (Et10) are free. My words: "change the free
ports that was populated to vlan 20, so i can just plug something into there on a short notice".

**Changed:** `default interface Ethernet2-3`, `no interface Port-Channel1`, then Et2, Et3 and
Et10 described `spare-vlan20`, access VLAN 20, portfast (Et10 already was VLAN 20). VLAN 40 (dmz)
was only on hella's bond; now only pfSense's trunk carries it, and no switch port uses it.
Applied in session `spare-vlan20` with a 5-minute commit timer; a second login showed the three
ports in VLAN 20, Port-Channel1 gone and every connected port still up. Then confirmed and
`write memory`.

## 2026-11-04 — patch panel re-cabling (evening), and a bad patch cable on Et11

**Why:** the panel plan in my vault ("Patch panel and switch re-cabling plan"): panel port =
switch port, every device keeps its switch port, so the switch config stays the same.

**Moved through the panel (no config change):** Et1 pfSense, Et4 odyn 10G, Et6 mimir, Et9 Wi-Fi
box, Et11 odyn management, Et12 yggdrasil, Et13 garm. Each came back at its old speed (10G on
Et4, Et6 and Et13; 1G on the rest).

**Bad cable:** Et11 (odyn management) linked for 8 s and 20 s around 23:20-23:23 and then stayed
down; odyn's own port showed no carrier either. odyn's default route goes out that port, so odyn
had no internet for about 30 minutes (its shares were fine, they use the 10G link). I swapped the
short front patch cable and Et11 came straight up at 1G (23:52:58), odyn's internet with it. The
old cable is bad: don't reuse it.

**Also seen:** something linked on Et14 from 23:22 to 23:44 (nothing is meant to be there yet),
most likely a cable in the wrong port for a while.

**Still to do:** Et19 elitebook, Et21 garm's BMC and Et8 mjolnir through the panel, and hella's
three cables out of the rack. Times in this entry are local (the switch logs in UTC).

## 2026-11-04 — Et30 and Et31 cleared

**Why:** the BMCs now use Et21 (garm) and Et22 (fenrir), so Et30 and Et31 had the same names
as those ports and nothing plugged in. My words: "clear them, i dont need eth 30 and 31".

**Changed:** `default interface Ethernet30-31` (no description, back to VLAN 1, no portfast).
Et32 `router-ipmi` stays as it was (access VLAN 10). Applied in session `clear-et30-31` with a
5-minute commit timer; a second login showed Et30-31 empty, Et32 unchanged and Et21 (garm's
BMC, mid-firmware-update) still up in VLAN 10. Then confirmed and `write memory`.

## 2026-11-04 — Et21 and Et22 for the BMCs (access VLAN 10)

**Why:** I redid some cables and plugged garm's BMC into Et21, and want Et21 and Et22 as the
BMC ports (Et21 garm, Et22 fenrir later). Et21 was unconfigured, so the BMC sat in VLAN 1 and
answered nowhere.

**Changed:** Et21 description `garm-ipmi`, Et22 `fenrir-ipmi`, both access VLAN 10 + portfast,
the same as Et30-32. Applied in session `bmc-21-22` with a 5-minute commit timer. Checked before
the commit: garm's BMC MAC `0c:c4:7a:c8:72:9b` was on Et21 (VLAN 1 before the change), a second
login showed Et21 and Et22 in VLAN 10, and the BMC page answered from mjolnir (HTTP 200) through
the firewall. Then confirmed and `write memory`; the BMC's MAC then showed in VLAN 10 on Et21.
Et30-32 are unchanged (VLAN 10, nothing plugged in), so `garm-ipmi` and `fenrir-ipmi` are each
on two ports for now.

## 2026-11-04 — Et13 for garm becomes a trunk (VLANs 20 and 50)

**Why:** garm's guests need VLAN 20 (servers) and VLAN 50 (Home Assistant), the same as on
hella's Port-Channel1. garm's own address moved to `vmbr1.20` (tagged) on a VLAN-aware `vmbr1`
on its first 10G port, so VMs move from hella with the same network settings. VLAN 40 is left
off: no guest on hella uses it, and hella's own bridge only carries 20 and 50.

**Changed:** Et13 `switchport mode trunk`, allowed VLANs `20,50`, the access VLAN line removed.
The native VLAN stays 1, which is not allowed, so untagged frames from garm are dropped. Applied
in session `garm-trunk` with an 8-minute commit timer, together with a timed switch of garm's
network file that had its own 9-minute rollback. Checked before the commit: garm came back on
10.0.20.11 (tagged 20) about 75 s later; from garm the gateway, DNS, the internet and its web
page answered, and from yggdrasil garm answered ping and https on 8006. Then garm's rollback
was cancelled, the session confirmed and `write memory`.

## 2026-11-04 — Et13 for garm (access VLAN 20)

**Why:** garm, the first helheim Proxmox node, gets its first 10G port (LAN3) on Et13, so the
Proxmox installer can reach the network at 10.0.20.11. Et13 becomes a trunk (VLANs 20 and 50
tagged, native off 20) once garm's `vmbr1` is set up.

**Changed:** Et13 description `garm`, access VLAN 20, portfast, the same as Et12 (yggdrasil).
Applied in session `garm-et13` with a 5-minute commit timer. A second login showed the new Et13
config with the session pending; then confirmed and `write memory`. Et13 was `notconnect` at
the time (garm not cabled yet).

## 2026-11-02 — VLAN 10 (mgmt) for the BMCs on Et30-32

**Why:** the Supermicro X10 boards (garm, fenrir and the X10SDV router) get their BMCs (IPMI)
on their own VLAN with no internet. Only the firewall routes VLAN 10, and it lets only mjolnir
reach a BMC, on 443 and 5900. 623 (IPMI) is blocked for everyone: the X10 BMC firmware 4.07
has 623 flaws that won't be fixed.

**Changed:** `vlan 10` named `mgmt`. Et30 `garm-ipmi`, Et31 `fenrir-ipmi`, Et32 `router-ipmi`
= access VLAN 10 + portfast. Et1 (the pfSense trunk) now also allows VLAN 10. Applied in a
config session with a 5-minute commit timer. Checked before the commit: from a second login
Et1 showed `Trunking VLANs Enabled: 10,20,40,50` and Et30-32 `static access, VLAN 10 (mgmt)`;
from mjolnir 1.1.1.1, Home Assistant (10.0.50.101), odyn (10.0.20.6) and pfSense (10.0.20.1)
still answered. Then confirmed and `write memory`. A Supermicro BMC (MAC `0c:c4:7a:c8:72:9b`,
garm's) showed up on Et32 right after, so garm's BMC is on Et32 for now (the labels may get
swapped later).

**Never:** an `interface Vlan10` on bifrost. `ip routing` is on, so it would route around the
firewall.

**Config file synced:** `bifrost-arista-core.cfg` now also has `vlan 40` (dmz) and the real
allowed lists on Et1 (10,20,40,50) and Port-Channel1 (20,40,50), which it was missing. The date
of the VLAN 40 change is not known.

### Commands applied (EOS)
```
enable
configure session mgmt-vlan10
vlan 10
   name mgmt
interface Ethernet1
   switchport trunk allowed vlan add 10
interface Ethernet30
   description garm-ipmi
   switchport mode access
   switchport access vlan 10
   spanning-tree portfast
interface Ethernet31
   description fenrir-ipmi
   switchport mode access
   switchport access vlan 10
   spanning-tree portfast
interface Ethernet32
   description router-ipmi
   switchport mode access
   switchport access vlan 10
   spanning-tree portfast
commit timer 00:05:00
configure session mgmt-vlan10 commit
write memory
```

---

## 2026-10-29 — Et19 for the elitebook (OctoPrint)

**Why:** the old HP EliteBook 8540p now runs OctoPrint next to the Ender-3 V3 SE, by the rack.
Et13 and up were unconfigured (default VLAN 1, no DHCP there).

**Changed:** Et19 = access VLAN 20 + portfast, description `elitebook-octoprint`. Applied in a
config session with a 5-minute commit timer, checked (link up at 1G, the laptop's MAC learned
on VLAN 20, admin login still fine), then confirmed and `write memory`.

### Commands applied (EOS)
```
enable
configure session elitebook-et19
interface Ethernet19
   description elitebook-octoprint
   switchport mode access
   switchport access vlan 20
   spanning-tree portfast
commit timer 00:05:00
configure session elitebook-et19 commit
write memory
```

---

## 2026-10-19 — SSH locked down: key-only, from mjolnir + yggdrasil only

**Why:** the fleet security audit (2026-10-19) flagged bifrost's OpenSSH 7.8 banner as
"known CVEs". Checked: the serious server-side OpenSSH flaws don't apply to 7.8
(CVE-2018-15473 was fixed in 7.8; regreSSHion CVE-2024-6387 affects 8.5–9.7 only; Terrapin
CVE-2023-48795 needs ChaCha20-Poly1305 or CBC, which the switch doesn't offer). The real
issues: the switch is end of life (EOS 4.28 is the last train for the 7050X series, bug
fixes ended 2025-03-20), so nothing new will be patched; and SSH accepted the admin
password (keyboard-interactive) from any address. So the management side is narrowed.

**Changed:** SSH only from mjolnir (10.0.20.100) and yggdrasil (10.0.20.21), via a standard
ACL on the SSH service; public-key login only (the password still works on the serial
console); `diffie-hellman-group14-sha1` and `hmac-sha1` removed. Applied in a config
session with a 5-minute commit timer, tested (mjolnir key login works, yggdrasil is offered
`publickey` only, mimir times out), then confirmed and `write memory`.

**Unchanged:** SNMP stays v2c read-only, limited to heimdall by `SNMP-RO` (now listed in
`bifrost-arista-core.cfg`, community left out).

**Recovery:** if mjolnir's key is lost or both hosts are down, use the serial console
(admin password), then add a host to `SSH-MGMT`.

### Commands applied (EOS)
```
enable
configure session harden-ssh
ip access-list standard SSH-MGMT
   10 permit host 10.0.20.100
   20 permit host 10.0.20.21
management ssh
   ip access-group SSH-MGMT in
   authentication protocol public-key
   key-exchange curve25519-sha256@libssh.org ecdh-sha2-nistp521 ecdh-sha2-nistp384 ecdh-sha2-nistp256
   mac hmac-sha2-512-etm@openssh.com hmac-sha2-256-etm@openssh.com hmac-sha2-512 hmac-sha2-256
   exit
commit timer 00:05:00
! tested from a new session, then:
configure session harden-ssh commit
write memory
```

---

## 2026-10-18 — yggdrasil on Et12; admin key now mjolnir's; config file synced

**Why:** yggdrasil (Lenovo ThinkCentre M93p) is the new always-on box outside hella that
runs hermes, on `10.0.20.21`. It needs one untagged VLAN 20 port and nothing else.

**Et12** was unused (default VLAN 1, no config). Now access VLAN 20 with portfast, so the
NixOS installer got DHCP at once. Link is 1G (onboard Intel I217-LM).

**Switch login:** Nexterm was removed from the fleet the same day; its key on `admin` was
replaced with mjolnir's (`username admin ssh-key ...`, then `write memory`), so changes
can be made from mjolnir with key login.

**Config file synced** with the running config, which had drifted from this repo:
Port-Channel2 is gone (odyn now uses Et4 alone as a trunk, native 20 + 30 tagged), Et5
(odyn's second port, 1G only) is shut down, and Et10 / Et11 are the hella and odyn
management ports (access VLAN 20). Dates of those older changes are not known.

### Commands applied (EOS)
```
enable
configure
interface Ethernet12
   description yggdrasil
   switchport mode access
   switchport access vlan 20
   spanning-tree portfast
   no shutdown
end
write memory
```

---

## 2026-07-01 — mimir on a single NIC: Et6 access VLAN 20 (unbundle Po3)

**Why:** mimir (the new NixOS AI box) shipped with a single onboard 10GbE NIC —
no dual-port NIC — so the pre-planned `Port-Channel3` LACP bond (Et6+Et7, trunk
20+30) can't form. Switched mimir to a plain **access** port instead, matching its
NixOS config (untagged, static `10.0.20.18`) and the mjolnir/Et8 convention.

**VLAN 30 impact (intentional):** mimir drops off the storage VLAN. Not needed —
TrueNAS (`odyn`) is on VLAN 20 at `10.0.20.6` (the same address heimdall uses for
NFS), so mimir gets full-10G **L2** access to storage on VLAN 20, no pfSense hairpin.

**Ports:** `Et6` = mimir. `Et7` = parked spare (shutdown) for a future 2nd NIC →
rebuild Po3.

### Commands applied (EOS)
```
enable
configure
!
interface Ethernet6
   no channel-group
interface Ethernet7
   no channel-group
!
no interface Port-Channel3
!
interface Ethernet6
   description mimir-nixos
   switchport mode access
   switchport access vlan 20
   spanning-tree portfast
   no shutdown
!
interface Ethernet7
   description spare (was mimir Po3; free for a future 2nd NIC)
   shutdown
!
end
write memory
```

### Before
```
interface Port-Channel3
   description mimir-nixos
   switchport mode trunk
   switchport trunk native vlan 20
   switchport trunk allowed vlan 20,30
   spanning-tree portfast
interface Ethernet6
   description mimir-p1
   channel-group 3 mode active
interface Ethernet7
   description mimir-p2
   channel-group 3 mode active
```

### After
```
interface Ethernet6
   description mimir-nixos
   switchport mode access
   switchport access vlan 20
   spanning-tree portfast
interface Ethernet7
   description spare (was mimir Po3; free for a future 2nd NIC)
   shutdown
!  (Port-Channel3 removed)
```

### Verify
```
show port-channel summary            ! Po3 should be gone
show interfaces Ethernet6 switchport ! Enabled, mode Access, Access VLAN 20
show interfaces status | in Et6|Et7  ! Et6 up when mimir is plugged in; Et7 disabled
```

### Revert (only if a dual-NIC upgrade happens later)
Recreate `Port-Channel3` as a 20+30 trunk, put Et6+Et7 back with
`channel-group 3 mode active`, and bond both NICs on mimir with 802.3ad.
