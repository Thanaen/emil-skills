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

[`scripts/sync-upstream.sh`](scripts/sync-upstream.sh) copies the upstream tree into `plugins/emil`, drops `version`, and records the upstream commit in `marketplace.json`. It then checks that the copy holds only Markdown and plugin metadata: no hooks, servers, monitors or other files, no tool grants or shell lines in a skill. Anything else sets `needs_review=true`.

[`sync-upstream.yml`](.github/workflows/sync-upstream.yml) runs the script every Monday and on demand from the Actions tab. When the copy changed, it commits to `main`. When the check flagged something, it pushes the commit to the `sync/upstream` branch instead and fails the run, so you review and merge it by hand.

To sync by hand, run `scripts/sync-upstream.sh`, then commit `plugins/emil` and `.claude-plugin/marketplace.json`.

GitHub disables scheduled workflows in a public repository after 60 days without activity. If upstream stays quiet that long, re-enable the workflow from the Actions tab.
