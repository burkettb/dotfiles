---
name: demo
description: Show a visible change as before and after pictures side by side in the thread, or as a short clip when the change is about motion. Use when Brandon says demo, demo it, show me, show me it working, record it, or asks for a before and after of something he can see.
---

# Demo

Brandon should understand the change by looking, with one line of text per side. Run this only when he asks. After finishing something visible, offer it in one line.

If nothing changed on screen, say so and show the smallest proof instead: the command and its output, or a small before and after table. Don't stage a visual for backend work.

## 1. Pick the format

- **Side by side pictures:** the default. Use it for layout, copy, color, new screens and anything else you can judge from a still.
- **Clip:** only when a still can't show it, such as an animation, a drag, a loading state or a flow that takes fewer steps, or when he asks for a video.

## 2. Set up both versions

- After is the change. Before is the commit it started from. Export that commit into scratch with `git archive <base>`, so his checkout and running servers stay untouched. For a new screen, show only after.
- Use made-up data in a separate data folder, the same for both. Never capture his real projects, accounts, mail or money.
- Give each version its own free port. Wait until it answers before opening it.

Use `preview_*` for web and `device_open` for a simulator. Without T3's tools, use the project's own browser tool.

## 3. Side by side

1. Put both versions in the same state at the same window size, starting around 600x760. Each picture is shown at about half the thread's width, so narrow the window until text is readable there. If the change only exists at desktop width, capture it wide and crop both to the part that changed.
2. Save each with `preview_snapshot` and `save=true`.
3. Join them into one image, before on the left: `ffmpeg -i before.png -i after.png -filter_complex "[0]pad=iw+48:ih:0:0:color=0x8a94a6[a];[a][1]hstack" -frames:v 1 side-by-side.png`. Read it to check, then embed it by absolute path. Above it, write **Left, before:** and **Right, after:** with one line each.

More than one screen or state means one image each, three at most.

## 4. Clip

1. Choose one job that shows the difference, in 2 to 5 actions, and do the same job in both versions. End on the result. Use a window around 1100x640.
2. Rehearse first. Run every action once and fix targets that miss or match twice. Then reload to a clean start.
3. Record. Actions run back to back, so hold about a second between them and two on the result: `preview_evaluate` with `new Promise(r => setTimeout(r, 1000))`.
4. Trim idle time and keep each clip under 15 seconds. `ffmpeg -ss <start> -i in.mp4 -vf "scale=1100:-2,fps=30" -an -c:v libx264 -crf 22 -pix_fmt yuv420p -movflags +faststart out.mp4`
5. Look before you show it: `ffmpeg -i out.mp4 -vf "fps=1,scale=550:-1,tile=3x5" -frames:v 1 sheet.png`, then read the image.
6. Embed the clips by absolute path, before first, with one line each.

## 5. Finish

- Redo it if text is unreadable, the difference isn't obvious or anything private shows.
- Say if the data is made up or a step was mocked. If it shows the change isn't better, say that too.
- Save the files outside scratch and give their paths so Brandon can drag them into the PR. `gh` can't upload them. Never post them anywhere yourself.
- Close the tab and stop the servers you started.

This skill is for showing real changes. Polished videos with a script, voice or motion graphics belong in creator-studio.
