{ pkgs, ... }:
let
  # claude code on kimi k3.1 pro through openrouter, plain `claude` stays on my claude plan
  # own settings, history and login state in ~/.claude-kimi, so ~/.claude is left alone
  # key, not in git: ~/.claude-kimi/openrouter-key
  claude-kimi = pkgs.writeShellScriptBin "claude-kimi" ''
    export CLAUDE_CONFIG_DIR="$HOME/.claude-kimi"
    keyfile="$CLAUDE_CONFIG_DIR/openrouter-key"
    if [ ! -s "$keyfile" ]; then
      echo "claude-kimi: no openrouter key in $keyfile" >&2
      exit 1
    fi
    # [1m] tells claude code the context is 1m, it is cut off before the request is sent
    model="moonshotai/kimi-k3.1-pro[1m]"

    export ANTHROPIC_BASE_URL="https://openrouter.ai/api"   # no /v1 here
    ANTHROPIC_AUTH_TOKEN="$(cat "$keyfile")"
    export ANTHROPIC_AUTH_TOKEN
    export ANTHROPIC_API_KEY=""
    # every role, so helpers and small background calls use kimi too
    export ANTHROPIC_DEFAULT_FABLE_MODEL="$model"
    export ANTHROPIC_DEFAULT_OPUS_MODEL="$model"
    export ANTHROPIC_DEFAULT_SONNET_MODEL="$model"
    export ANTHROPIC_DEFAULT_HAIKU_MODEL="$model"
    export CLAUDE_CODE_SUBAGENT_MODEL="$model"
    exec ${pkgs.claude-code}/bin/claude --model "$model" "$@"
  '';
in
{
  environment.systemPackages = with pkgs; [
    claude-code
    claude-kimi
    gh
  ];
}
