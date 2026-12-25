#!/bin/bash
# Starts the agent screen and the T3 Code server. There is no systemd in the
# container, so this does what the t3os user services do on a PC.
set -euo pipefail
conf=$HOME/.config/t3os
mkdir -p "$conf"

if [[ ! -s $conf/vncpasswd ]]; then
  (umask 077
    openssl rand -hex 4 >"$conf/vnc-password"
    vncpasswd -f <"$conf/vnc-password" >"$conf/vncpasswd")
fi

# A restart keeps the container's /tmp, and a stale lock stops Xvnc.
rm -f /tmp/.X99-lock /tmp/.X11-unix/X99

# Listens on all addresses of the container. compose.yaml publishes it on the
# host's loopback address only.
Xvnc :99 -geometry 1440x900 -depth 24 -rfbport 5999 -SecurityTypes VncAuth \
  -PasswordFile "$conf/vncpasswd" -AlwaysShared -desktop "$(hostname)" &
for _ in $(seq 200); do [[ -S /tmp/.X11-unix/X99 ]] && break; sleep 0.2; done
dbus-launch --exit-with-session openbox --config-file /etc/xdg/t3os/openbox-rc.xml &
/usr/local/lib/t3os/panel main &

# The desktop MCP server, so agents can see and use the screen.
claude mcp get desktop >/dev/null 2>&1 ||
  claude mcp add --scope user desktop -e T3OS_DISPLAY=:99 -- /usr/bin/python3 /usr/local/lib/t3os/desktop_mcp.py >/dev/null
grep -qs '^\[mcp_servers.desktop\]' "$HOME/.codex/config.toml" || cat >>"$HOME/.codex/config.toml" <<'TOML'

[mcp_servers.desktop]
command = "/usr/bin/python3"
args = ["/usr/local/lib/t3os/desktop_mcp.py"]
env = { T3OS_DISPLAY = ":99" }
default_tools_approval_mode = "approve"
TOML

cd "$HOME/Code"
(($#)) || set -- t3 serve --host 0.0.0.0 --port 3773
exec "$@"
