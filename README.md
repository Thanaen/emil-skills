# emil-skills

Claude Code plugin marketplace for [emilkowalski/skills](https://github.com/emilkowalski/skills), kept in sync automatically.

```bash
claude plugin marketplace add Thanaen/emil-skills
claude plugin install emil@emil-skills --scope user
```

Then enable auto-update in `/plugin` → Marketplaces → emil-skills.

Skills are invoked as `/emil:<skill>`, e.g. `/emil:animate`.

## How the sync works

Upstream's `plugin.json` pins `"version": "1.0.0"`, so a marketplace that points straight at that repository never delivers new skills: Claude Code sees the same version and keeps its cached copy.

This repository keeps a copy in `plugins/emil` with the `version` field removed. Claude Code then versions the plugin by the commit that last changed that folder, so each sync reaches auto-update.

[`sync-upstream.yml`](.github/workflows/sync-upstream.yml) runs every Monday and on demand from the Actions tab. It calls [`scripts/sync-upstream.sh`](scripts/sync-upstream.sh), which:

- compares upstream `HEAD` with the commit recorded in `marketplace.json` and stops there when they match;
- otherwise copies the upstream tree into `plugins/emil`, drops `version`, and records the new commit;
- commits to `main` when the copy holds only skills and docs. If upstream adds hooks, MCP/LSP servers, monitors or binaries, it pushes a `sync/upstream-<sha>` branch and fails the run so a human reviews it.

Run `scripts/sync-upstream.sh` locally to sync by hand.
