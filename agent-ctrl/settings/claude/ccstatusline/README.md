# ccstatusline

Status line setup for the ccstatusline tool.

| File | Purpose |
| --- | --- |
| `settings.json` | ccstatusline's own config (widgets, layout, colors). The live copy is `~/.config/ccstatusline/settings.json`, which should link here. |
| `quota.sh` | Custom Command widget that prints the OmniRoute quota left (5h, 7d) for the provider behind the current model. |

The widget path inside `settings.json` is `/home/ac/.agent-ctrl/settings/claude/ccstatusline/quota.sh`. `~/.agent-ctrl` links to the catalog working tree (`nixos/modules/apps/ai/agents.nix`), so the path stays valid after a clone.

`agent-ctrl apply claude` also renders this folder to `~/.claude/ccstatusline/`. That copy is not read by ccstatusline; the file it reads is the `~/.config` link.
