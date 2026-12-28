---
name: demo
description: Record a short clip of the real app before and after a visible change and play it in the thread, so Brandon can watch the change work. Use when Brandon says demo, demo it, record it, show me it working, or asks for a before and after of something he can see.
---

# Demo

Brandon should understand the change by watching, with one line of text per clip. Run this only when he asks. After finishing something visible, offer it in one line.

If nothing changed on screen, say so and show the smallest proof instead: the command and its output, or a small before and after table. Don't stage a visual for backend work.

## 1. Set up both versions

- After is the change. Before is the commit it started from. Export that commit into scratch with `git archive <base>`, so his checkout and running servers stay untouched. For a new screen, skip before.
- Use made-up data in a separate data folder, the same for both. Never record his real projects, accounts, mail or money.
- Give each version its own free port. Wait until it answers before opening it.

## 2. Pick one job

Choose the one thing a person would do that shows the difference, in 2 to 5 actions. Do the same job in both versions and end on the result. If the change needs two jobs to explain, make two demos.

## 3. Record

In T3 Code, use `preview_*` for web and `device_open` for a simulator. Without them, use the project's own browser tool, or say recording isn't available and take screenshots.

1. Set the window to about 1100x640 so text is readable in the thread. For phone layouts use a phone preset.
2. Rehearse first. Run every action once and fix targets that miss or match twice. Then reload to a clean start.
3. Start recording, act, stop. Actions run back to back, so hold about a second between them and two on the result: `preview_evaluate` with `new Promise(r => setTimeout(r, 1000))`.

## 4. Check it

- Trim idle time at both ends and keep each clip under 15 seconds. `ffmpeg -ss <start> -i in.mp4 -vf "scale=1100:-2,fps=30" -an -c:v libx264 -crf 22 -pix_fmt yuv420p -movflags +faststart out.mp4`
- Look before you show it: `ffmpeg -i out.mp4 -vf "fps=1,scale=550:-1,tile=3x5" -frames:v 1 sheet.png`, then read the image. Retake if an action failed, text is unreadable, the difference isn't obvious or anything private shows.

## 5. Show it

Embed the clips by absolute path, before first:

**Before:** <what's slow, missing or confusing, one line>
**After:** <what's better, one line>

Say if the data is made up or a step was mocked. If the clip shows the change isn't better, say that too.

Save the clips outside scratch and give their paths so Brandon can drag them into the PR. `gh` can't upload them. Never post them anywhere yourself. Close the tab and stop the servers you started.

This skill is for showing real changes. Polished videos with a script, voice or motion graphics belong in creator-studio.
