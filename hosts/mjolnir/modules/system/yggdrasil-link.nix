{ lib, pkgs, pkgs-unstable, ... }:

# hermes on yggdrasil reaches mjolnir two ways: mcp servers over ssh with a key that starts
# nothing else, and claude's skills, notes and context pushed from here with `claude-to-yggdrasil`
let
  repo = "/home/christina/nixos-dotfiles";
  # hermes' own worktree of my repo, branch `hermes`: its edits never touch my working tree,
  # and i merge what i want into main
  hermesTree = "/home/christina/nixos-dotfiles-hermes";
  # the word hermes sends picks the server. blender: the same blender lab mcp claude runs,
  # it needs my blender open (extension on localhost:9876). wowx: ~/projects/testwowexportai/mcp.js,
  # its native module is built for this node, the one in my profile. dotfiles and dotfiles-git:
  # files and git in hermes' worktree, no shell and no push
  yggdrasilMcp = pkgs.writeShellScript "yggdrasil-mcp" ''
    export PATH=${lib.makeBinPath [ pkgs.uv pkgs.git pkgs.nodejs pkgs.imagemagick ]}:$PATH
    # stdout is the mcp channel, so git's output goes to stderr
    worktree() {
      [ -d ${hermesTree} ] && return
      if git -C ${repo} rev-parse -q --verify refs/heads/hermes >/dev/null; then
        git -C ${repo} worktree add ${hermesTree} hermes >&2
      else
        git -C ${repo} worktree add -b hermes ${hermesTree} main >&2
      fi
    }
    case "''${SSH_ORIGINAL_COMMAND:-blender}" in
      blender) exec uvx --from "git+https://projects.blender.org/lab/blender_mcp.git#subdirectory=mcp" blender-mcp ;;
      wowx) cd /home/christina/projects/testwowexportai && exec node mcp.js ;;
      dotfiles) worktree || exit 1; exec ${pkgs.mcp-server-filesystem}/bin/mcp-server-filesystem ${hermesTree} ;;
      # 26.05's mcp-server-git (2026.1.26) is marked insecure (CVE-2026-134465), unstable's has the fix. back to pkgs once 26.05 has it
      dotfiles-git) worktree || exit 1; exec ${pkgs-unstable.mcp-server-git}/bin/mcp-server-git --repository ${hermesTree} ;;
    esac
    echo "this key only starts the blender, wowx, dotfiles or dotfiles-git MCP servers" >&2
    exit 1
  '';
  # the agents on hermes-nix and openbot get my blender and nothing else
  blenderOnly = pkgs.writeShellScript "blender-mcp-only" ''
    export PATH=${lib.makeBinPath [ pkgs.uv pkgs.git pkgs.imagemagick ]}:$PATH
    if [ "''${SSH_ORIGINAL_COMMAND:-}" = blender ]; then
      exec uvx --from "git+https://projects.blender.org/lab/blender_mcp.git#subdirectory=mcp" blender-mcp
    fi
    echo "this key only starts the blender MCP server" >&2
    exit 1
  '';
in
{
  users.users.christina.openssh.authorizedKeys.keys = [
    # hermes' mcp key, /var/lib/hermes-ssh/id_ed25519 on yggdrasil
    ''restrict,command="${yggdrasilMcp}" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEAh74ChiC+JFYRzamn8iwVW03txv1S8HgkDxUvOqCXb hermes-mcp@hermod''
    # hermes' mcp key on hermes-nix (made on the vm, never left it): my blender only, only from its address
    ''restrict,from="10.0.20.25",command="${blenderOnly}" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIe9rGlineYeQwqrrKlZjk0QdP6jMyIhB63O1vIYk6e8 hermes-mcp@hermes-nix''
    # openbot's mcp key on the openbot vm (made there, never left it): my blender only, only from its address
    ''restrict,from="10.0.20.26",command="${blenderOnly}" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN+f4zNkkaWNvUbcC4Gj/xna9neKXSursKdsXZQKxiqE openbot-mcp@openbot''
    # my own key on yggdrasil, a full login
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJqRu0/cwcMKm5+Rxm8jx8GfpaqCtPieqGaxetVH8Prj hermod"
  ];

  # the same script copies claude's skills and notes to hermes on hermes-nix (`claude-to-hermes`)
  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "claude-to-yggdrasil";
      runtimeInputs = with pkgs; [ coreutils findutils gnugrep gnused gnutar openssh ];
      text = builtins.readFile ./claude-to-yggdrasil.sh;
    })
    (pkgs.writeShellApplication {
      name = "claude-to-hermes";
      runtimeInputs = with pkgs; [ coreutils findutils gnugrep gnused gnutar openssh ];
      text = "target=hermes-nix\n" + builtins.readFile ./claude-to-yggdrasil.sh;
    })
  ];
}
