# emil-skills

Claude Code plugin marketplace for [emilkowalski/skills](https://github.com/emilkowalski/skills), kept in sync automatically.

```bash
claude plugin marketplace add Thanaen/emil-skills
claude plugin install emil@emil-skills --scope user
```

Then enable auto-update in `/plugin` → Marketplaces → emil-skills.

On claude.ai or Claude Desktop, add `Thanaen/emil-skills` as a marketplace instead and leave **Sync automatically** on. The plugin then also loads in Claude Code when you sign in with that account.

Skills are invoked as `/emil:<skill>`, e.g. `/emil:animate`.

## How the sync works

Upstream's `plugin.json` pins `"version": "1.0.0"`, so a marketplace that points straight at that repository never delivers new skills: Claude Code sees the same version and keeps its cached copy.

This repository keeps a copy in `plugins/emil` with the `version` field removed. Claude Code then versions the plugin by the commit that last changed that folder, so each sync reaches auto-update.

[`scripts/sync-upstream.sh`](scripts/sync-upstream.sh) copies the upstream tree into `plugins/emil`, drops `version`, and records the upstream commit in `marketplace.json`. It then checks that the copy holds only Markdown and plugin metadata: no hooks, servers, monitors or other files, no tool grants or shell lines in a skill. Anything else sets `needs_review=true`.

[`sync-upstream.yml`](.github/workflows/sync-upstream.yml) runs the script every Monday and on demand from the Actions tab. When the copy changed, it opens a pull request from the `sync/upstream` branch and merges it. When the check flagged something, it leaves the pull request open and fails the run, so you review and merge it by hand.

The pull request matters: claude.ai re-syncs a personal marketplace when a pull request merges, but ignores direct pushes to `main` ([anthropics/claude-code#93825](https://github.com/anthropics/claude-code/issues/93825)). If you push to `main` by hand, select **Check for updates** on the marketplace in claude.ai.

The workflow needs **Settings → Actions → General → Allow GitHub Actions to create and approve pull requests**.

To sync by hand, run `scripts/sync-upstream.sh`, then commit `plugins/emil` and `.claude-plugin/marketplace.json` and merge them through a pull request.

GitHub disables scheduled workflows in a public repository after 60 days without activity. If upstream stays quiet that long, re-enable the workflow from the Actions tab.
