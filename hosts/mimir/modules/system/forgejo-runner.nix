{ lib, pkgs, ... }:

# the forgejo actions runners for git.oryxserver.org (yggdrasil). jobs from .forgejo/workflows run as a
# plain user straight on this box: they build the hosts and upload the result to the nix cache.
# one runner per repo, each with its own token, so a token only reaches its own repo.
# ci has its own nix store on brunnr, with its temp files and caches. only the build folders are on the
# boot disk (nvme): unpacking and compiling is lots of small files, slow on the spinning disks, and nix
# deletes each folder when its build ends
let
  ci = "/srv/ci-store";
  builds = "/var/lib/ci-builds";   # on the nvme: nix unpacks and compiles here, the result goes into ci's store
  gib = n: toString (n * 1024 * 1024 * 1024);

  # runner -> its uuid in forgejo. its token is in /var/lib/secrets/forgejo-runner-<name>.runner-token
  # (root 0600, just the token). both came from each runner's old .runner file when 26.11 dropped
  # registration tokens (2026-12-11)
  runners = {
    mimir = "e85caeb7-a50e-4f4b-8e31-4eb082a8c75b";      # jivsan/nixos-dotfiles
    modgud = "62a93a80-6bb6-4aa6-94bd-77109389d1fd";     # jivsan/modgud-vps-nix
    helheim = "88388873-bd6c-4fe4-913d-875691f297cd";    # jivsan/talos-helheim
    # jivsan/wowsims-image. its build runs wowsims' code (a new upstream commit every week), only ever
    # inside a bubblewrap sandbox: no network, no tokens, nothing of this box but its own work folder,
    # so it can't reach ncps' uploads on localhost, ci's store or the other runners' files (that repo's
    # scripts/build.sh). its push is a step of its own that runs nothing of wowsims
    wowsims = "3d5cc476-f968-441e-abed-dd719d31def3";
  };
in
{
  fileSystems.${ci} = {
    device = "brunnr/ci-store";
    fsType = "zfs";
    options = [ "nofail" ];
  };

  # a fixed user instead of a dynamic one, so the files in ci's store keep their owner.
  # it keeps its old name from before 26.11, ci's store belongs to it
  users.users.gitea-runner = {
    isSystemUser = true;
    group = "gitea-runner";
  };
  users.groups.gitea-runner = { };

  services.forgejo-runner = {
    instances = lib.mapAttrs (name: uuid: {
      enable = true;
      hostPackages = with pkgs; [ bash coreutils findutils gnugrep gnused gitMinimal nix ];
      # systemd hands the token to the runner (LoadCredential), it never goes in the nix store
      secrets.server.connections.default.token_url = "/var/lib/secrets/forgejo-runner-${name}.runner-token";
      settings = {
        server.connections.default = {
          url = "https://git.oryxserver.org";
          inherit uuid;
        };
        runner.labels = [ "nixos:host" ];
        runner.capacity = 1;
        runner.timeout = "6h";
        runner.envs = {
          # brunnr/ci-store has a 300G quota: nix cleans it when less than 60G is free, down to 120G free
          NIX_CONFIG = "store = ${ci}\nmin-free = ${gib 60}\nmax-free = ${gib 120}\nbuild-dir = ${builds}";
          TMPDIR = "${ci}/tmp";
          XDG_CACHE_HOME = "${ci}/cache";
        };
        cache.enabled = false;
      };
    }) runners;
  };

  systemd.services = lib.mapAttrs' (name: _: lib.nameValuePair "forgejo-runner-${name}" {
    unitConfig.RequiresMountsFor = [ ci ];
    serviceConfig = {
      DynamicUser = lib.mkForce false;
      User = "gitea-runner";
      Group = "gitea-runner";
      PrivateTmp = true;
      ReadWritePaths = [ ci builds ];
      ExecStartPre = [
        "+${pkgs.coreutils}/bin/install -d -o gitea-runner -g gitea-runner ${ci} ${ci}/tmp ${ci}/cache"
        "+${pkgs.coreutils}/bin/install -d -m 0700 -o gitea-runner -g gitea-runner ${builds}"
      ];
      # idle priority, so comfyui, the llms and octane keep the box
      CPUSchedulingPolicy = "idle";
      IOSchedulingClass = "idle";
    };
  }) runners;

  # leftovers from cancelled jobs (a new push cancels the old run) go after 2 days.
  # jobs time out after 6h, so a running build is never touched.
  # the same for ci's temp folder and the old build folder on brunnr (nix built there before build-dir).
  # "e" only cleans, it never makes the folder, so nothing lands on the boot disk if brunnr isn't mounted
  systemd.tmpfiles.rules = [
    "d ${builds} 0700 gitea-runner gitea-runner 2d"
    "e ${ci}/tmp - - - 2d"
    "e ${ci}/nix/var/nix/builds - - - 2d"
  ];

  nix.settings = {
    max-jobs = 4;
    cores = 8;
  };
}
