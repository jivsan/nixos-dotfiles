{ pkgs, ... }:
{
  programs.bash = {
    enable = true;
    shellAliases = {
      btw = "echo i use nixos, btw";
    };
    initExtra = ''
      PS1='\[\e[38;2;255;79;163m\][\u@\h:\[\e[38;2;45;226;230m\]\w\[\e[38;2;255;79;163m\]]\$\[\e[0m\] '
      fastfetch

      # comfyui runs on demand (autoStart is off), so the vram stays free until i want it
      comfyui() {
        case "$1" in
          start)  sudo systemctl start podman-comfyui && echo "ComfyUI → http://127.0.0.1:8188" ;;
          stop)   sudo systemctl stop podman-comfyui && echo "ComfyUI stopped (VRAM released)" ;;
          status) systemctl status podman-comfyui --no-pager ;;
          logs)   sudo journalctl -u podman-comfyui -f ;;
          *)      echo "usage: comfyui {start|stop|status|logs}" ;;
        esac
      }
    '';
  };

  home.packages = [ pkgs.fastfetch ];
}
