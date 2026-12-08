## unbox-sandbox - A Sandboxed Claude Code

A container in which Claude Code works unattended, without permission prompts, while the LAN and the Unraid server stay out of its reach. On every start, it firewalls itself against the LAN (the internet stays open), drops the capability to change those rules, and only then starts Claude as an unprivileged user, in bypass mode, with Remote Control. There's no root and no sudo inside.

**You don't need to install this container yourself:** [Unbox](https://forums.unraid.net/topic/201489-plugin-unbox-a-sandboxed-claude-code-for-unraid/), a plugin, creates and manages these sandboxes for you and switches host access per sandbox. The container also runs on its own from the Docker tab.

### Links

- **GitHub:** https://github.com/kaedinger/unbox-sandbox
- **Image:** `ghcr.io/kaedinger/unbox-sandbox` (https://github.com/kaedinger/unbox-sandbox/pkgs/container/unbox-sandbox)
- **Issues / feature requests:** https://github.com/kaedinger/unbox-sandbox/issues
- **License:** GPLv2

The README has the details: how it works, first start, host access, configuration. Please read its notes on [host access](https://github.com/kaedinger/unbox-sandbox#host-access) before you switch it on.

### Screenshots

Inside the sandbox: the LAN is blocked, the internet is open, no root, no sudo:

![Inside the sandbox: LAN blocked, internet open, no root](https://raw.githubusercontent.com/kaedinger/unbox-sandbox/main/images/scr_terminal.png)

Claude Code in the sandbox, in bypass mode, explaining its own rules:

![Claude Code in the sandbox, in bypass mode](https://raw.githubusercontent.com/kaedinger/unbox-sandbox/main/images/scr_claude.png)

### Installation

**With [Unbox](https://forums.unraid.net/topic/201489-plugin-unbox-a-sandboxed-claude-code-for-unraid/) (recommended):** install Unbox from Community Applications (search for **Unbox**), add a sandbox, click **Install Claude** in its row. Unbox downloads the image and creates the container, which then shows up on the Docker tab like any other.

**Via Community Applications:** search for **unbox-sandbox** and click Install. Without Unbox, Claude Code is then installed once from the container's console: three commands, see [First start](https://github.com/kaedinger/unbox-sandbox#first-start) in the README.

Either way, the sandbox then shows up under its name at claude.ai/code.

### Requirements

- x86_64
- A Claude subscription: Remote Control needs a claude.ai login, an API key isn't enough

### AI disclaimer / History

The sandbox was built so Claude Code could work on Unraid plugins unattended, on the server it develops for, without being able to touch anything else on it. It was designed and written with Claude Code, and tested on my own server.

<sub>Current version when this post was written: 2026.12.08.36660</sub>
