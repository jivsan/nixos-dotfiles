#!/bin/sh
set -eu

# podman recreates the container on restart. keep node dependencies in a
# persistent venv while inheriting the image's torch and raylight packages.
# a future python minor version gets a separate venv without erasing the old one.
version=$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')
VIRTUAL_ENV="/app/venv/$version"
if [ ! -x "$VIRTUAL_ENV/bin/python" ]; then
    python -m venv --system-site-packages "$VIRTUAL_ENV"
fi
export VIRTUAL_ENV
export PATH="$VIRTUAL_ENV/bin:$PATH"
export PIP_CONSTRAINT=/app/constraints.txt
export UV_CONSTRAINT=/app/constraints.txt

# uv ignores inherited site packages when installing dependencies. use pip
# so manager sees the image's cuda wheels. only touch its use_uv setting.
if [ "${2:-}" = main.py ]; then
    config=/app/ComfyUI/user/__manager/config.ini
    if [ ! -f "$config" ]; then
        mkdir -p "${config%/*}"
        printf '[default]\nuse_uv = False\n' > "$config"
    elif grep -Eiq '^[[:blank:]]*use_uv[[:blank:]]*[:=]' "$config"; then
        if grep -Eiq '^[[:blank:]]*use_uv[[:blank:]]*[:=][[:blank:]]*true' "$config"; then
            sed -i -E '/^\[default\]/,/^\[/s/^([[:blank:]]*use_uv[[:blank:]]*[:=][[:blank:]]*)true/\1False/I' "$config"
        fi
    else
        sed -i '/^\[default\]/a use_uv = False' "$config"
    fi
fi
exec "$@"
