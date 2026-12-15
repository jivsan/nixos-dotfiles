# runs as root before openbot's container starts (hosts/openbot/modules/system/openbot.nix).
# it puts my mcp servers and my context into the agents' own settings in /data:
# - codex: a marked block in ~/.codex/config.toml, replaced on every start
# - claude: the same names in "mcpServers" of ~/.claude.json, set on every start
# - both: a marked block in ~/.codex/AGENTS.md and ~/.claude/CLAUDE.md
# what openbot or i put there outside my parts stays as it is. a file that doesn't parse is left alone.
# usage: openbot-seed.py <data dir> <uid> <servers.json> <context.md>
import json
import os
import sys
import tomllib

data, uid = sys.argv[1], int(sys.argv[2])
with open(sys.argv[3]) as f:
    servers = json.load(f)  # {"name": ["command", "arg", ...]}
with open(sys.argv[4]) as f:
    context = f.read().strip() + "\n"

TOML_BEGIN = "# >>> openbot vm: mcp servers (hosts/openbot in nixos-dotfiles, replaced on every start)"
TOML_END = "# <<< openbot vm"
MD_BEGIN = "<!-- >>> openbot vm: context (hosts/openbot in nixos-dotfiles, replaced on every start) -->"
MD_END = "<!-- <<< openbot vm -->"


def own(path):
    os.chown(path, uid, uid)


def mkdir(path):
    os.makedirs(path, mode=0o700, exist_ok=True)
    own(path)


def read(path):
    try:
        with open(path) as f:
            return f.read()
    except FileNotFoundError:
        return ""


def write(path, text, mode):
    tmp = path + ".openbot-vm-new"
    with open(tmp, "w") as f:
        f.write(text)
    os.chmod(tmp, mode)
    own(tmp)
    os.replace(tmp, path)


def without_block(text, begin, end):
    while begin in text:
        i = text.index(begin)
        j = text.find(end, i)
        if j < 0:
            break
        text = text[:i] + text[j + len(end):].lstrip("\n")
    return text.strip("\n")


def with_block(text, begin, end, body):
    rest = without_block(text, begin, end)
    block = begin + "\n" + body.rstrip("\n") + "\n" + end
    return (rest + "\n\n" if rest else "") + block + "\n"


codex = os.path.join(data, ".codex")
claude = os.path.join(data, ".claude")
mkdir(codex)
mkdir(claude)

# codex: a server of the same name outside my block wins (two tables of one name would break the file)
path = os.path.join(codex, "config.toml")
old = read(path)
try:
    theirs = tomllib.loads(without_block(old, TOML_BEGIN, TOML_END)).get("mcp_servers", {})
except tomllib.TOMLDecodeError as e:
    print(f"openbot-seed: {path} doesn't parse ({e}), left as it is", file=sys.stderr)
else:
    lines = []
    for name, argv in servers.items():
        if name in theirs:
            continue
        lines += [
            f"[mcp_servers.{name}]",
            f"command = {json.dumps(argv[0])}",
            f"args = {json.dumps(argv[1:])}",
            "startup_timeout_sec = 30",  # ssh first, then the server
            "",
        ]
    write(path, with_block(old, TOML_BEGIN, TOML_END, "\n".join(lines)), 0o600)

# claude: my names are mine, set on every start
path = os.path.join(data, ".claude.json")
old = read(path)
try:
    conf = json.loads(old) if old.strip() else {}
except json.JSONDecodeError as e:
    print(f"openbot-seed: {path} doesn't parse ({e}), left as it is", file=sys.stderr)
else:
    mcp = conf.setdefault("mcpServers", {})
    for name, argv in servers.items():
        mcp[name] = {"type": "stdio", "command": argv[0], "args": argv[1:], "env": {}}
    write(path, json.dumps(conf, indent=2) + "\n", 0o600)

for path in (os.path.join(codex, "AGENTS.md"), os.path.join(claude, "CLAUDE.md")):
    write(path, with_block(read(path), MD_BEGIN, MD_END, context), 0o644)

print("openbot-seed: mcp servers " + ", ".join(servers) + " and the context are in place")
