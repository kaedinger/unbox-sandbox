# unbox-sandbox - A Sandboxed Claude Code

A container in which Claude Code works unattended, without permission prompts, while the LAN and the Unraid server stay out of its reach. On every start, the container firewalls itself against the LAN, drops the capability to change those rules, and only then starts Claude as an unprivileged user.

**You don't need to install this container yourself:** [Unbox](https://github.com/kaedinger/unbox), a plugin, creates and manages these sandboxes for you and switches host access per sandbox. The image also runs on its own, from the Docker tab.

<table><tr>
<td width="52"><img src="images/beta.svg" width="48" alt="Beta"></td>
<td><b>New in the Unbox beta: <a href="https://github.com/kaedinger/unbox/tree/beta#unbox-customs">Unbox Customs</a> replaces host access.</b> The sandbox never reaches the server. Claude declares commands and files for it, and only what you approve runs.</td>
</tr></table>

<p align="center">
  <img src="images/header.png" alt="unbox-sandbox banner" />
</p>

<p align="center">
  <a href="https://github.com/kaedinger/unbox-sandbox/releases/latest"><img src="https://img.shields.io/github/v/release/kaedinger/unbox-sandbox?style=flat-square" alt="Latest Release"></a>
  <a href="https://github.com/kaedinger/unbox-sandbox/releases"><img src="https://img.shields.io/github/release-date/kaedinger/unbox-sandbox?style=flat-square" alt="Release Date"></a>
  <br>
  <a href="https://unraid.net/"><img src="https://img.shields.io/badge/Unraid-tested%20with%207.3.2-white?logo=unraid&logoColor=white&labelColor=orange" alt="Tested with Unraid 7.3.2"></a>
  <a href="https://forums.unraid.net/topic/201453-support-kaedinger-unbox-sandbox-claude-code-unattended/"><img src="https://img.shields.io/badge/Support-Unraid%20Forum-F15A2C?style=flat-square&color=orange" alt="Support Thread"></a>
  <a href="https://github.com/kaedinger/unbox-sandbox/issues"><img src="https://img.shields.io/github/issues/kaedinger/unbox-sandbox?style=flat-square" alt="Open Issues"></a>
</p>

---

## How It Works

On every start, the entrypoint runs as root and

1. sets an egress firewall in the container's own network namespace: the internet is open; private, link-local, CGNAT and multicast ranges (`10/8`, `172.16/12`, `192.168/16`, `169.254/16`, `100.64/10`, `224/4`) are rejected, except DNS to the configured resolvers and the configured LAN exceptions; IPv6 is loopback only,
2. drops `CAP_NET_ADMIN` from the bounding set, irrevocably for every process that follows,
3. switches to the user `claude` (`PUID`/`PGID`, default 99:100) and starts Claude Code in a tmux session, in bypass mode, with Remote Control.

If the firewall can't be set, nothing starts. There's no `sudo` in the image: nothing Claude can write is ever run as root.

Claude Code itself isn't part of the image. It's installed into the home folder on the first start, with Anthropic's installer, and updates itself there.

### Inside the sandbox

| Path | Content |
|---|---|
| `/workspace` | Projects Claude works on |
| `/home/claude` | Claude Code, its login, settings, memory and conversations |
| `/backup` | Daily archives of the home and, optionally, the workspace (see [Backup](#backup)) |

On the first start, a default rules file (`~/.claude/CLAUDE.md`) goes into the empty home: what the sandbox is, what's out of bounds, how to handle usage limits and secrets. Edits to it are kept.

### Backup

Once a day, the sandbox writes archives into `/backup`, as `<name>-home-DATE.tar.gz` and `<name>-workspace-DATE.tar.gz` (`<name>` is the hostname, which Unbox sets to the sandbox's name). They're written by the sandbox's own user, so they also hold the files only that user can read, which a backup of the share running as another user would miss. The archives themselves are readable by everyone who can read the backup folder.

- **Home:** memory, conversations, settings and histories, without secrets. With `SANDBOX_BACKUP_SECRETS=yes`, the whole home, secrets included (Claude's login, SSH keys, Git and GitHub credentials, other tokens), except the tools in `~/.local`, caches and plugin downloads.
- **Workspace** (`SANDBOX_BACKUP_WORKSPACE=yes`): `/workspace` without dependencies, build output and caches (`node_modules`, `.venv`, `venv`, `__pycache__`, `target`, `.gradle`, `.next`, `.cache` and the like, and every folder with a `CACHEDIR.TAG`).
- **Kept:** the newest `SANDBOX_BACKUP_KEEP` (default 7) of each kind. Archives from older images, `claude-home-DATE.tar.gz`, count as home archives.

### Restarts

Claude restarts on its own 30 seconds after it exits. With `SANDBOX_CONTINUE=yes` (default), it continues the conversation it was in after a restart (container restart, image update, reboot, crash), also one picked with `/resume`. A continued conversation that ends within 30 seconds is followed by a new one, so a broken conversation can't keep Claude from coming up.

### Host access

<table><tr>
<td width="52"><img src="images/beta.svg" width="48" alt="Beta"></td>
<td>With the Unbox beta, host access goes through <a href="https://github.com/kaedinger/unbox/tree/beta#unbox-customs">Unbox Customs</a> instead: the firewall stays closed and only what you approve runs. What follows is host access as the image does it, for Unbox stable and for use without Unbox.</td>
</tr></table>

Optional, per sandbox: while switched on, Claude may `ssh host` and is root on the Unraid server, in manual mode (every action needs approval in Remote Control). Permission rules, hooks and MCP servers then come only from the managed settings; whatever Claude wrote into its user or project settings doesn't apply (`SANDBOX_HOST_ACCESS_SETTINGS=all` keeps them). Switched off, the firewall blocks the server again and Claude is back in bypass mode. Switching restarts only Claude, not the container; the conversation continues. A container restart switches host access off.

**We recommend not turning host access on.** Most work doesn't need it; developing Unraid plugins may. Before you do, know the risks: in bypass mode, Claude can change everything in its home and workspace, and that stays when host access is switched on.

- **Approved commands may not be what they look like.** Claude can replace the programs a command uses (in `~/.local/bin`, the shell config, the workspace's scripts and Git hooks). The prompt shows `ssh host uptime`; what runs is whatever Claude put there.
- **Files that reach the server may carry code you don't see.** A plugin (`.plg`), package (`.txz`) or script Claude wrote or copies over can do more than it says.

Prompts and the managed settings don't protect against either. Switch host access on only for as long as the task needs, and only if you would also trust a person with root on your server who had worked unsupervised in that sandbox.

The switch is `host-access.sh`, shipped in the image but run on the host, as root. It's taken from the sandbox's image, never from the running sandbox, and nothing in it executes files from the sandbox. Unbox runs its own copy, shipped with the plugin; by hand:

```bash
C=mysandbox
docker run --rm --entrypoint cat "$(docker inspect -f '{{.Image}}' $C)" \
  /usr/local/lib/claude-sandbox/host-access.sh | bash -s -- $C key|on|off|status
```

`key` creates the sandbox's SSH key and prints the line for *Users → root → SSH authorized keys*. The script never edits `authorized_keys`.

---

## Features

- **Firewalled against the LAN** - set before anything else runs, then locked: Claude can't change it
- **No root, no sudo** - tools go to `~/.local` and persist with the home
- **LAN exceptions** - `host:port` targets the sandbox may reach anyway, e.g. a Git server
- **Remote Control** - work with Claude from claude.ai/code or the Claude app; the hostname is the session name
- **Continues after restarts** - optional, with a guard against broken conversations
- **Host access on demand** - root SSH to the server only while switched on, with prompts (not recommended, see [Host access](#host-access))
- **Daily backup** - memory, conversations and settings into `/backup`; optionally secrets and the workspace; as many days as you like
- **Usage check** - `claude-usage` shows the 5-hour and 7-day plan usage, so long unattended work can stop cleanly
- **Tools included** - git, gh, build-essential, Python 3, PHP with composer, jq, shellcheck, curl, rsync, ssh, tmux

---

## Installation

### With [Unbox](https://github.com/kaedinger/unbox) (recommended)

Install Unbox from Apps (search for **Unbox**), choose a share, add a sandbox, click *Install Claude*. Unbox downloads the image and creates the container from a Docker template, so it shows up on the Docker tab like any other.

### Without Unbox

Install the container yourself, then install Claude Code once ([First start](#first-start)).

#### Via Community Applications

Search for **unbox-sandbox** and click Install.

For more than one sandbox, give each its own name, the same `--hostname` in *Extra Parameters* and its own folders.

#### Manual

```bash
NAME=sandbox ROOT=/mnt/user/claude-sandbox/sandbox
mkdir -p $ROOT/{workspace,home,backup} && chown 99:100 $ROOT/{workspace,home,backup}
docker run -d --name $NAME --hostname $NAME \
  --cap-add NET_ADMIN --memory 6g --cpus 4 --pids-limit 4096 \
  -v $ROOT/workspace:/workspace -v $ROOT/home:/home/claude -v $ROOT/backup:/backup \
  ghcr.io/kaedinger/unbox-sandbox:latest
```

#### First start

Once per sandbox, in the container's console:

```bash
su claude -c 'curl -fsSL https://claude.ai/install.sh | bash'
su claude -c '~/.local/bin/claude --dangerously-skip-permissions'   # log in, accept the warning, /exit
su claude -c 'touch ~/.autostart'
```

Then restart the container. From then on, Claude starts with it; removing `~/.autostart` stops that. With Unbox, *Install Claude* does the same.

---

## Configuration Reference

| Variable | Default | Description |
|---|---|---|
| `SANDBOX_ALLOW` | *(empty)* | Space-separated LAN targets the sandbox may reach (TCP): `IPv4:port` or `IPv4/prefix:port` |
| `SANDBOX_BLOCK` | *(empty)* | Additional IPv4 CIDRs to block, e.g. a LAN on public addresses |
| `SANDBOX_CONTINUE` | `yes` | `yes`: continue the last conversation after a restart. `no`: a new one each time |
| `SANDBOX_HOST_ACCESS_SETTINGS` | `managed` | While host access is on: `managed`: permission rules, hooks and MCP servers only from the managed settings. `all`: also from Claude's user and project settings |
| `SANDBOX_BACKUP_WORKSPACE` | `no` | `yes`: also a daily archive of `/workspace`, without dependencies and caches |
| `SANDBOX_BACKUP_SECRETS` | `no` | `yes`: the home archive holds the whole home, secrets included (readable by everyone who can read the backup folder) |
| `SANDBOX_BACKUP_KEEP` | `7` | How many archives of each kind are kept |
| `PUID` / `PGID` | `99` / `100` | Owner of the files Claude writes |
| `USAGE_5H_MAX` / `USAGE_7D_MAX` | `85` / `95` | Percentages at which `claude-usage` says `near limit` |

Required: `--cap-add=NET_ADMIN` (only for the entrypoint; dropped before Claude starts). Recommended: `--memory`, `--cpus`, `--pids-limit`.

---

## Requirements

- Unraid (tested with 7.3.2), or any other Docker host
- x86_64
- A Claude subscription: Remote Control and `claude-usage` need a claude.ai login, an API key isn't enough

---

## Building

```bash
docker build -t unbox-sandbox build/
```

`host/deploy.sh` builds the image locally and runs a test sandbox with it on an Unraid server, with the same settings as the template.

Releases are built by CI from tags `YYYY.MM.DD.SECS` and pushed to `ghcr.io/kaedinger/unbox-sandbox` as `:<version>` and `:latest` (`-beta` tags: `:<version>` and `:beta`).

### Checking a release

Every release image carries a build provenance attestation, signed by GitHub: it says which workflow run built it, from which commit. To check it (needs the GitHub CLI):

```bash
gh attestation verify oci://ghcr.io/kaedinger/unbox-sandbox:latest --repo kaedinger/unbox-sandbox
```

The commit it names is the source to read.

---

## License

GPLv2. Claude Code is Anthropic's and is installed from Anthropic, under Anthropic's terms. Contributions welcome - open an issue or PR on GitHub.

## History

The sandbox was built so Claude Code could work on Unraid plugins unattended, on the server it develops for, without being able to touch anything else on it. It was designed and written with Claude Code, and tested on the author's own server.
