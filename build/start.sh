#!/bin/bash
# The mounted home hides the image's skeleton files; restore them once.
[ -f "$HOME/.bashrc" ] || cp -rn /etc/skel/. "$HOME/"
# Default sandbox rules; once present, the user's edits win.
[ -f "$HOME/.claude/CLAUDE.md" ] ||
  install -D -m 644 /usr/local/share/claude-sandbox/CLAUDE.md "$HOME/.claude/CLAUDE.md"
# Claude Code's offer of its fullscreen renderer would hold the autostart loop below,
# with no one at the terminal, until answered. A tui setting ends the offer; "default"
# keeps the renderer as it is. One set by the user stays.
s=$HOME/.claude/settings.json
if [ -s "$s" ] && ! jq -e 'has("tui")' "$s" >/dev/null 2>&1; then
  if jq '.tui = "default"' "$s" >"$s.tmp"; then mv "$s.tmp" "$s"; else rm -f "$s.tmp"; fi
fi
# Daily archive of memory/transcripts into /backup (becomes a child of the
# "sleep infinity" below; host-access.sh recognises it by that).
/usr/local/bin/sandbox-backup &

if [ -f "$HOME/.autostart" ] && command -v claude >/dev/null; then
  # Command passed to new-session directly: no race with shell startup.
  # Remote Control name = hostname, which is set to the container name.
  # Restarts Claude while ~/.autostart exists; afterwards drops to a shell.
  # The conversation to continue is taken by its ID: the managed SessionStart hook
  # writes the one Claude is in to ~/.last-session (on start, /clear and /resume;
  # only for this Claude, marked by SANDBOX_MAIN). --continue (the newest one) is
  # the fallback; it misses a /resume'd conversation nothing was written to yet.
  # ~/.switch-to (written by Unbox, which then stops Claude): start right away in
  # the conversation it names.
  # ~/.switching (held by host-access.sh while it switches the permission mode):
  # wait until it's gone (at most 60 s), then continue the last conversation.
  # SANDBOX_CONTINUE (default yes): also continue it after any other restart
  # (container restart, image update, reboot, crash), if there is one for
  # /workspace. A continued start that ends within 30 s starts fresh next time,
  # so a broken conversation can't keep Claude from coming up.
  tmux new-session -d -s main -c /workspace \
    'keep=; case "${SANDBOX_CONTINUE:-yes}" in [Nn]*|0|[Ff]alse|[Oo]ff) ;; *) keep=1 ;; esac
     resume() {
       id=$(head -c 64 "$1" 2>/dev/null | tr -d "[:space:]")
       case $id in ""|*[!0-9a-f-]*) ;; *)
         [ -f ~/.claude/projects/-workspace/"$id".jsonl ] && { cont="--resume $id"; return; } ;; esac
       ls ~/.claude/projects/-workspace/*.jsonl >/dev/null 2>&1 && cont=--continue
     }
     cont=
     [ -n "$keep" ] && resume ~/.last-session
     while [ -f ~/.autostart ]; do
       [ -f ~/.switch-to ] && { resume ~/.switch-to; rm -f ~/.switch-to; }
       t=$SECONDS
       SANDBOX_MAIN=1 claude $cont --dangerously-skip-permissions --remote-control "$HOSTNAME"
       rc=$? short=$(( SECONDS - t < 30 )) cont=
       if [ -f ~/.switch-to ]; then
         echo "claude stopped to switch the conversation"
       elif [ -f ~/.switching ]; then
         echo "claude stopped for a permission mode switch, continuing when done"
         for _ in $(seq 60); do [ -f ~/.switching ] || break; sleep 1; done
         resume ~/.last-session
       else
         [ -n "$keep" ] && [ "$short" = 0 ] && resume ~/.last-session
         echo "claude exited ($rc), restarting in 30 s${cont:+, continuing the conversation} (rm ~/.autostart to stop)"
         sleep 30
       fi
     done
     exec bash'
else
  tmux new-session -d -s main -c /workspace
fi
exec sleep infinity
