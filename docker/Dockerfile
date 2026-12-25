# The t3os agent box as a container: Ubuntu 26.04, the t3os tool list and agent
# screen, Claude Code, Codex and T3 Code. No installer, kernel, firewall,
# Tailscale or per-session screens. Builds for amd64 and arm64.
# Build from the repo root: docker compose -f docker/compose.yaml build
FROM ubuntu:26.04

ARG TARGETARCH
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8

COPY stick/root/usr/local/lib/t3os/packages.sh /usr/local/lib/t3os/packages.sh

# The package lists come from t3os, so they follow upstream. avahi has no use here.
RUN apt-get update \
 && apt-get install -y ca-certificates curl \
 && bash -c '. /usr/local/lib/t3os/packages.sh \
    && add_github_source && apt-get update \
    && base=(); for p in "${base_packages[@]}"; do [[ $p == avahi-daemon ]] || base+=("$p"); done \
    && apt-get install -y "${base[@]}" "${screen_packages[@]}" "${electron_packages[@]}" \
       sudo tini openssl libglib2.0-bin xz-utils' \
 && curl -fsSL -o /tmp/chrome.deb "https://dl.google.com/linux/direct/google-chrome-stable_current_${TARGETARCH}.deb" \
 && apt-get install -y /tmp/chrome.deb \
 && rm -rf /tmp/chrome.deb /var/lib/apt/lists/* \
 && ln -sf /usr/bin/fdfind /usr/local/bin/fd

# The base image may ship an "ubuntu" user on uid 1000.
RUN userdel -r ubuntu 2>/dev/null || true; \
    useradd -m -u 1000 -s /bin/bash user \
 && echo 'user ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/user \
 && chmod 440 /etc/sudoers.d/user

USER user
WORKDIR /home/user
ENV HOME=/home/user \
    PATH=/home/user/.local/bin:/home/user/.local/share/vite-plus/bin:/home/user/.vite-plus/bin:/home/user/.local/share/pnpm/bin:/home/user/.bun/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# CODEX_HOME is separate here so that the program stays in the image and only
# the logins and settings (~/.codex) live in a volume.
RUN curl -fsSL https://downloads.claude.ai/claude-code-releases/bootstrap.sh | bash -s latest
RUN curl -fsSL https://chatgpt.com/codex/install.sh | CODEX_HOME=$HOME/.codex-dist CODEX_NON_INTERACTIVE=1 sh
RUN curl -fsSL https://t3.codes/install.sh | sh
RUN curl -fsSL https://vite.plus | bash
RUN curl -fsSL https://astral.sh/uv/install.sh | UV_NO_MODIFY_PATH=1 sh
RUN curl -fsSL https://bun.sh/install | bash
RUN npx -y playwright@latest install --with-deps chromium \
 && sudo rm -rf /var/lib/apt/lists/* && rm -rf ~/.npm/_cacache

USER root
COPY stick/root/usr/local/lib/t3os/ /usr/local/lib/t3os/
COPY stick/root/usr/local/share/ /usr/local/share/
COPY stick/root/etc/xdg/t3os/ /etc/xdg/t3os/
COPY stick/root/etc/gtk-3.0/settings.ini /etc/gtk-3.0/settings.ini
COPY stick/root/etc/gtk-4.0/settings.ini /etc/gtk-4.0/settings.ini
COPY stick/root/usr/share/glib-2.0/schemas/90_t3os.gschema.override /usr/share/glib-2.0/schemas/
COPY docker/AGENTS.md /etc/claude-code/CLAUDE.md
COPY docker/google-chrome /usr/local/bin/google-chrome
COPY --chmod=755 docker/entrypoint.sh /usr/local/bin/t3os-container

# The same openbox changes as stick/root/usr/local/sbin/t3os-desktop-setup.
RUN chmod 755 /usr/local/bin/google-chrome /usr/local/lib/t3os/panel /usr/local/lib/t3os/release \
 && sed -e 's|<name>Clearlooks</name>|<name>t3os</name>|' -e 's|<number>4</number>|<number>1</number>|' \
      /etc/xdg/openbox/rc.xml > /etc/xdg/t3os/openbox-rc.xml \
 && glib-compile-schemas /usr/share/glib-2.0/schemas \
 && fc-cache -f \
 && mkdir -p /etc/codex \
 && python3 -c 'import json; m = open("/etc/claude-code/CLAUDE.md").read(); open("/etc/codex/managed_config.toml", "w").write("developer_instructions = " + json.dumps(m) + "\n")' \
 && install -d -m 1777 /tmp/.X11-unix

USER user
RUN mkdir -p ~/Code ~/.claude ~/.codex ~/.config/t3os ~/.t3/userdata
ENV DISPLAY=:99 T3OS_DISPLAY=:99 CLAUDE_CONFIG_DIR=/home/user/.claude
EXPOSE 3773 5999
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/t3os-container"]
