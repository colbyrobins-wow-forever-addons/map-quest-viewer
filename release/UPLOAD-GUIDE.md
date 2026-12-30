# CurseForge upload kit

Current prepared release: **0.6.1**. Follow `../DEVELOPMENT.md` and the release
gate in `../../WOW-ADDON-PRACTICES.md`. Public upload is a separate step.

## Automated upload

Pushing a `v<version>` tag runs `.github/workflows/ci-release.yml`, which checks
that the tag matches the TOC version and that `release/changelog-<version>.md`
exists, then creates the GitHub Release and uploads the packaged ZIP (one
`MapQuestViewer` folder) to CurseForge as Forever / 1.60.1, type Release, with
that changelog. CurseForge upload needs the `CF_API_TOKEN` repository secret and
`## X-Curse-Project-ID` in the TOC; without them the job warns and skips
CurseForge. The file upload fields below are for manual uploads. The project
description, logo, and other project fields are updated by hand.

## One-time setup

1. Create the GitHub repository
   `colbyrobins-wow-forever-addons/map-quest-viewer` and push `main` (done 2026-12-06).
2. Create the CurseForge project with the project fields below.
3. Copy the project ID from the project page (About This Project) into
   `MapQuestViewer/MapQuestViewer.toc` as `## X-Curse-Project-ID: <id>` (done: 1856733).
4. Create a CurseForge API token (CurseForge → API Tokens) and save it as the
   `CF_API_TOKEN` secret on the GitHub repository.

## Project fields

| Field | Value |
| --- | --- |
| Game | World of Warcraft |
| CurseForge project ID | 1856733 (in the TOC as `## X-Curse-Project-ID`) |
| Name | Map Quest Viewer |
| Suggested slug | map-quest-viewer |
| Summary | Click a quest icon on the world map to see its objectives, progress, and rewards in a quick card. Click the next icon to switch. |
| Project class | Addons |
| Main category | Map & Minimap |
| Additional categories | Quests & Leveling |
| Logo | `project-icon.png` in this folder, 512 × 512 PNG, drawn by `../assets/render-icon.py` (original artwork) |
| Description | Paste `curseforge-description.md` using Markdown mode |
| Comments | Enabled for feedback |
| Experimental | Off for normal distribution |
| License | MIT License (matches `LICENSE` in the repository) |
| Source / issue URL | Source: https://github.com/colbyrobins-wow-forever-addons/map-quest-viewer · Issues: https://github.com/colbyrobins-wow-forever-addons/map-quest-viewer/issues |
| Dependencies | None |

Check that the proposed name is available before submitting.

## File upload fields

- File: `dist/MapQuestViewer-0.6.1.zip` (manual uploads only; CI uploads its own).
- Display name: **Map Quest Viewer 0.6.1 — Forever**.
- Game version type/flavor: **Forever**.
- Supported game version: **1.60.1** (interface 16001).
- Release type: **Release**.
- Changelog: paste `changelog-0.6.1.md`.
- Dependencies / related projects: none required.

If Forever or 1.60.1 is unavailable in your upload form, stop and verify the
game/project selection or contact CurseForge support. Do not substitute Retail
or Classic Era.

## Submission steps

1. Sign into the CurseForge author dashboard and create a World of Warcraft
   addon project with the project fields above.
2. Paste `curseforge-description.md` as the description, in Markdown mode.
3. Choose the MIT License before submission.
4. Finish the one-time setup above (project ID in the TOC, `CF_API_TOKEN`).
5. Push the `v0.6.1` tag; CI uploads the file. Or upload the ZIP by hand
   with the file fields above.
6. Submit for moderation and watch the project notifications for approval or
   requested changes.

## Optional screenshots

Real in-game captures are in `screenshots/`. Upload them on the project's
Images tab with these captions:

| File | Caption |
| --- | --- |
| `screenshots/quest-card-in-progress.png` | Click a quest icon on the map: the card shows its objectives, progress, and rewards. |
| `screenshots/quest-card-ready-item-reward.png` | Finished quests say "Ready to turn in", with item rewards in their quality color. |

Still wanted, optional: a quest with a "Choose one" reward list. Never present a mockup as an in-game screenshot.

## Copy-ready upload assistant prompt

```text
Help me create a new CurseForge World of Warcraft addon project named Map Quest Viewer. Use the metadata and exact copy in release/UPLOAD-GUIDE.md and release/curseforge-description.md. Choose the MIT License. Main category Map & Minimap, additional category Quests & Leveling. Upload release/project-icon.png as the project logo. Set the source link to https://github.com/colbyrobins-wow-forever-addons/map-quest-viewer and the issues link to https://github.com/colbyrobins-wow-forever-addons/map-quest-viewer/issues. There are no required addon dependencies. Select Forever / 1.60.1 only for any file; do not claim compatibility with Retail or Classic Era. Prepare all fields for review and stop before final public submission.
```

## Announcement copy

```text
I made Map Quest Viewer for WoW Forever: click a quest icon on the world map and a small card shows its objectives, progress, and rewards. Click the next icon to switch quests, with no Back button, or snap the card beside the map. Buttons over the quest log untrack everything, track your zone's quests, collapse every zone, or hide the on-screen quest list. /mqv turns it on or off. Available on CurseForge: [paste your approved project link]
```

## References

- https://support.curseforge.com/support/solutions/articles/9000197241-creating-and-submitting-a-project
- https://support.curseforge.com/support/solutions/articles/9000199552-project-submission-guide-and-tips
