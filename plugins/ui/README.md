# ui

Proves UI claims in a real browser.

| Kind | Name | What it does |
|------|------|--------------|
| Skill | `prove-ui` | Turns a UI claim into measurable specs, checks the app is running, and reports one verdict per spec with a screenshot path. |
| Agent | `ui-checker` | Drives the browser in its own context, measures the DOM and computed styles, saves screenshots and a replayable `checks.md`. Spawned by `prove-ui`. Runs on `haiku`. |

```
/prove-ui no horizontal scroll on /checkout at 375px http://localhost:5173
```

## Requires

Playwright MCP, registered under the name `playwright`. The agent's tool list is `mcp__playwright__*`, so a server with another name is invisible to it. Install command, from the [vendor README](https://github.com/microsoft/playwright-mcp):

```
claude mcp add playwright npx @playwright/mcp@latest
```

Without it, the agent falls back to the project's own `@playwright/test`. Without both, every claim comes back `cannot prove here`.

## How it decides

The verdict always comes from a value read out of the page: `scrollWidth`, a bounding box, a computed color, a contrast ratio. Screenshots are evidence for the human reading the report. A model looking at a picture and saying "looks right" is a self-report, so a claim with no measurable form comes back `cannot prove here` with its screenshot. Every measurement also returns the path and the HTTP status of the page it ran on, so a login wall or a 404 page cannot pass as the route the claim names. A contrast ratio is computed in the page, not by the model.

## With core

A UI acceptance criterion in `plan.md` names the route, viewport, theme, and measured value, then `/prove-ui`. `ship` runs it like any other criterion. Output goes to `.scratch/<slug>/ui/`.

## What it does not do

- **Pixel-diff visual regression.** Baselines need durable storage and deterministic rendering. Put them in the project's test suite: Playwright `toHaveScreenshot`, Chromatic, or Percy.
- **Start the dev server.** The sandbox cannot see or stop a server started by another command, so you start it.
- **Upload screenshots to the MR.** Attach them yourself from `.scratch/<slug>/ui/`.
- **Log in.** No credential goes to the agent. Log in yourself, or give a test-account route.
