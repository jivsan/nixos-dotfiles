# nixos-dotfiles

this is the nixos config for all my machines. one flake, one source of truth, everything declarative.
a ryzen workstation with an rtx card, a little lenovo mini pc that runs my agents and a bunch of self hosted
stuff on proxmox, all on my own vlans behind an arista switch.

**NixOS 26.11 (Zokor)** · flakes + [home-manager](https://github.com/nix-community/home-manager) · git user `jivsan`

## how i work on this

i only ever edit on `mjolnir`. i commit there and push, and every other machine just does `git pull origin main`.
they also pull by themselves every two minutes, but they never rebuild on their own, so a change goes from
mjolnir to github to the host and then i rebuild on that host.

after a push forgejo builds every host on mimir and puts the result in my nix cache there, so the rebuild on a host
downloads instead of compiling. `deploy` on mjolnir does the pull and the rebuild on the hosts for me when i don't
want to ssh into each one, and renovate opens pull requests for updates. all of it is in
[`docs/ci-and-nix-cache.md`](docs/ci-and-nix-cache.md).

## hosts

everything sits on vlan 20 (`10.0.20.0/24`). heimdall, njord, hermes-nix and openbot are vms on `helheim`, my two node
proxmox cluster (`garm` and `fenrir`), next to my talos kubernetes cluster. yggdrasil is its own little box, so
my agents keep running even when the cluster is down, and it's the cluster's third vote. the elitebook is an old
laptop that only runs octoprint for my 3d printer.

| host        | ip            | what it does                                                                   | desktop                                                 |
|-------------|---------------|--------------------------------------------------------------------------------|---------------------------------------------------------|
| `mjolnir`   | `10.0.20.100` | my workstation and daily driver (5900X, RTX 5070 Ti)                           | oxwm on X11 by default and Hyprland too, picked in `ly` |
| `heimdall`  | `10.0.20.17`  | headless services vm with traefik, immich, paperless, vaultwarden, homarr, grafana and huginn | none                                     |
| `mimir`     | `10.0.20.18`  | headless ai box (5950X, a GTX 1070 until my two V100s are in) with llm, comfyui, immich ml, the ci runner, my nix cache and the engine for my wowsims page (sims.oryxserver.org, the page itself is in my cluster) | none |
| `njord`     | `10.0.20.20`  | headless finance vm running [sure](https://github.com/we-promise/sure), walled off from everything else | none                    |
| `yggdrasil` | `10.0.20.21`  | lenovo thinkcentre m93p mini pc, always on and outside the cluster. it runs hermes on kimi k3 with tools for the vault, blender and wow assets, my self hosted apps (forgejo, n8n) with their data on odyn, renovate, and the cluster's third vote | none |
| `hermes-nix` | `10.0.20.25` | a small vm on `garm` (2 cores, 4 gb) that only runs hermes, with my vault, the knowledge graphs, my dotfiles and claude's notes to read. the vm itself is made by opentofu in `~/my-code/hermes-nix` | none |
| `openbot` | `10.0.20.26` | a vm on `garm` (4 cores, 8 gb) that only runs openbot (openbot.run) in docker: claude and codex on my plans, with my vault, the graphs, my dotfiles to read and my blender. the container reaches the internet but not my lan, only pi-hole and the two ssh servers its key may use. the vm itself is made by opentofu in `~/my-code/openbot` | none |
| `elitebook` | `10.0.20.22`  | my old hp elitebook 8540p next to the ender-3 v3 se. it only runs octoprint, i slice on mjolnir and save the g-code in `/mnt/ratatoskr/3dprint` | none |

> these are only the nixos hosts. the switch, pfsense, truenas and a pihole lxc aren't nixos, they're in the
> network part below.

## homelab network

the network is built around an **Arista DCS-7050TX-48** called `bifrost`, the norse bridge between the realms,
which felt right for a switch. it runs arista eos and not nixos, so it isn't a flake host. its config lives in
[`network/`](network/).

pfsense does the routing on a stick, the arista is a plain layer 2 core, and vlans keep my trusted stuff away from
iot. storage gets its own private vlan that never touches the router.

| vlan | name     | subnet         | what's on it                                        |
|------|----------|----------------|-----------------------------------------------------|
| 10   | mgmt     | `10.0.10.0/24` | the bmcs of garm, fenrir and the router. only mjolnir can reach them, no internet |
| 20   | trusted  | `10.0.20.0/24` | workstation, proxmox, nas, services and yggdrasil   |
| 30   | storage  | `10.0.30.0/24` | private fast path to the nas, layer 2 only with no gateway |
| 50   | iot-wifi | `10.0.50.0/24` | wifi, esp32 and shelly stuff, home assistant        |

pfsense is `.1` on vlan 20 and 50 and does all the routing between vlans. dns goes client → pfsense → pihole
(`10.0.20.4`, an lxc on `fenrir`, and a second one at `10.0.20.53` in my kubernetes cluster) → unbound → the root
servers, so ad blocking is in the path for everyone.

iot on vlan 50 gets dns and the internet but is firewalled off from every private subnet. trusted can reach
everything, home assistant too, through pfsense's stateful return path, so the block only goes one way.

**switch ports**

| port        | device                           | mode                                |
|-------------|----------------------------------|-------------------------------------|
| Et1         | pfsense                          | trunk, native 20 with 10, 40 and 50 tagged |
| Et2 and Et3 | spare (were `hella`)             | access vlan 20                      |
| Et4         | `odyn` (truenas)                 | trunk, native 20 with 30 tagged     |
| Et5         | `odyn` second port               | shut down, that port only does 1G   |
| Et6         | `mimir`                          | access vlan 20, single 10G          |
| Et7         | spare for a second mimir nic     | shut down                           |
| Et8         | `mjolnir`                        | access vlan 20, 10G                 |
| Et9         | tp link switch for iot and wifi  | access vlan 50                      |
| Et10        | spare (was hella's management)   | access vlan 20                      |
| Et11        | `odyn` management                | access vlan 20                      |
| Et12        | `yggdrasil`                      | access vlan 20                      |
| Et13        | `garm` (proxmox)                 | trunk, vlans 20 and 50              |
| Et14        | `fenrir` (proxmox)               | trunk, vlans 20 and 50              |
| Et19        | `elitebook` (octoprint)          | access vlan 20                      |
| Et21        | `garm` bmc                       | access vlan 10                      |
| Et22        | `fenrir` bmc                     | access vlan 10                      |
| Et32        | router bmc                       | access vlan 10                      |
| Et35/1      | `garm` 40G card                  | trunk, vlans 20 and 50, 40G         |

the switch is at `10.0.20.2` (ssh, eos), pfsense at `10.0.20.1`, and proxmox on `fenrir` at
`https://10.0.20.10:8006` and on `garm` at `https://10.0.20.11:8006`.

## quick start

```bash
git clone https://github.com/jivsan/nixos-dotfiles ~/nixos-dotfiles
cd ~/nixos-dotfiles

# build the host you're on
sudo nixos-rebuild switch --flake .#mjolnir      # or #heimdall, #yggdrasil ...

# push yggdrasil straight from mjolnir (it builds here, the mini pc only switches)
nixos-rebuild switch --flake .#yggdrasil --target-host christina@10.0.20.21 --sudo

# or from mjolnir: every host gets the commit on forgejo's main, from mimir's cache
deploy                  # every host but mjolnir
deploy heimdall mimir   # only these, --dry first to see what would restart

# after changing flake inputs
nix flake lock
```

rebuilds don't break anything. if something goes wrong i roll back with `sudo nixos-rebuild switch --rollback`
or just pick an older generation at boot.

## what's in here

```
flake.nix            # the entry point with the inputs, mkHost and all the hosts
hosts/               # one folder per host: default.nix, home.nix, hardware and the modules only that host uses
modules/system/      # os modules two or more hosts share (boot, nix, users, neovim, odyn mounts …)
modules/home/        # home modules two or more hosts share (git, neovim, shell, terminal …)
modules/apps/        # app modules two or more hosts share (blender, claude code, codex, herdr …)
config/              # program configs (nvim, alacritty) and the st and dmenu sources
network/             # the homelab network, arista eos config and pfsense runbook (not nixos)
odyn/                # the truenas parts the hosts depend on: appdb (postgres) and the appdata datasets (not nixos)
docs/                # documentation, runbooks for octane, comfyui and the ai gateway in docs/misc
```

every host is put together the same way: its own folder under `hosts/` plus the shared modules it picks.
the full breakdown is in [`docs/nixos-structure.md`](docs/nixos-structure.md).

## highlights

**two desktops on the workstation.** oxwm (X11) and Hyprland (Wayland) live side by side as `ly` sessions, fully
separate, and switching between them has no side effects.

**Hyprland in lua** (0.55) riced in my neon look, pink and cyan. the configs are out of store symlinks, so i edit
and it hot reloads without a rebuild.

**bleeding edge gpu stack on `mjolnir`.** it takes `boot.kernelPackages`, and with it the nvidia driver, from
`nixpkgs-unstable` instead of the pinned 26.11: right now kernel 7.3 with the stable 620 driver on the open module
(`modules/system/nvidia-driver.nix`). everything else on the host still comes from 26.11. mimir runs the 580
legacy driver on the closed module instead, the last one for the 1070 and the V100s, with cuda 12.

**self hosted stack on `heimdall`** with immich, paperless, vaultwarden and homarr behind traefik, watched by
prometheus, loki and grafana.

**[muninn](docs/muninn-agentic-os.md), my agentic os.** an obsidian vault on `odyn` is shared memory for me and my
agents. huginn's agents tidy and file the vault on `heimdall`, the config repo is a knowledge graph they can query,
and the `brain` page shows it all live in 3d.

**yggdrasil, the world tree.** a tiny thinkcentre that's always on and sits outside the cluster, so hermes keeps
going even when proxmox is down. hermes is the agent i talk to, with tools into the vault and the dotfiles graph,
blender on mjolnir and wowx for game assets, which it exports and upscales on a shared folder on the nas. the
install script is in `hosts/yggdrasil/install.sh`.

**hermes-nix, hermes on its own.** a light vm on garm with only hermes and what it needs to know my setup: the
vault with my session reports, the knowledge graphs, my dotfiles and claude's notes. opentofu makes the vm
(`~/my-code/hermes-nix`), and after one install it's `deploy hermes-nix` like the rest. it's in t3 code on mjolnir too,
with mistral on mimir as the model (`hosts/hermes-nix/modules/system/t3code.nix`).

**openbot, my agents in a box.** openbot (openbot.run) runs claude and codex on my claude and chatgpt plans, and i
use it from openbot.run/app or my phone. its agents have full access inside their container and never ask, so the
container is the fence: docker remaps its users, its network reaches the internet but not my lan, and its own ssh
key only starts blender on mjolnir and the graphs on heimdall. the image is pinned to one release by digest; a
new release is a new pin and `deploy openbot`. the vm is `~/my-code/openbot`.

**helheim, my kubernetes cluster.** talos vms on garm and fenrir, built by opentofu and run by flux from
`~/my-code/talos-helheim`: searxng, my second pihole and the wowsims page live there.

**my finances stay on their own vm.** sure runs on `njord` and its nftables only accepts port 3000 from heimdall's
traefik, instead of sharing the services box.

**a vlan split network** behind `bifrost`, with trusted, storage and iot kept apart, pfsense routing on a stick,
pihole dns, and iot firewalled off the trusted side.

**reproducible end to end.** a fresh machine is one command away from being exactly what it was.

## docs

| file                                                                   | what's in it                                            |
|------------------------------------------------------------------------|---------------------------------------------------------|
| [`docs/nixos-structure.md`](docs/nixos-structure.md)                   | how the repo is laid out and how hosts are put together |
| [`docs/deploying-services.md`](docs/deploying-services.md)             | adding and deploying self hosted services               |
| [`docs/deploy-new-host.md`](docs/deploy-new-host.md)                   | bringing a brand new host into the flake                |
| [`docs/heimdall-docs.md`](docs/heimdall-docs.md)                       | the services vm in detail                               |
| [`docs/yggdrasil.md`](docs/yggdrasil.md)                               | the control box: everything running on it (forgejo, hermes) |
| [`docs/ci-and-nix-cache.md`](docs/ci-and-nix-cache.md)                 | ci on forgejo, the nix cache on mimir, renovate, `deploy` |
| [`docs/apps-on-odyn.md`](docs/apps-on-odyn.md)                         | apps on yggdrasil with their data and database on odyn  |
| [`odyn/README.md`](odyn/README.md)                                     | what's set up on odyn (truenas) for the hosts           |
| [`docs/muninn-agentic-os.md`](docs/muninn-agentic-os.md)               | the vault, the agents and the knowledge graph           |
| [`network/bifrost-arista-core.cfg`](network/bifrost-arista-core.cfg)   | the arista switch config                                |
| [`network/CHANGELOG.md`](network/CHANGELOG.md)                         | what changed on the network and why                     |
