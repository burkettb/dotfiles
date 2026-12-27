---
name: product
description: "Find, prototype and compare ideas that make a product better, easier or more enjoyable to use, including redesigns, rewrites and platform changes. Use for /product or when Brandon asks for product discovery, new feature ideas, a v2 or a reinvention. Use /hunt for bugs, /drain for approved tasks and /panel to grade something that already exists."
---

# Product

Think like a product manager with taste. Start with the outcome people want and ask whether you'd build it this way today. The current workflow, architecture and platform are choices you can challenge. Brandon's explicit constraints aren't.

Look for ideas everyone using the product would notice: new capabilities, a simpler flow, something that could disappear entirely. Edge cases and bug fixes belong in hunt.

## Scope

Run only when asked. Never schedule it. Take the mode from Brandon's words:

- **Explore** (default): read-only, in chat. A few directions and one recommendation, no scoring or delegating. Stop there.
- **Prototype:** build competing ideas locally, each with something he can run. Stop at the comparison.
- **Build:** implement the agreed idea. If he already picked a narrow change, skip the competing concepts. For anything large, agree on a short spec first.

A rewrite or platform change can be the recommendation. Get his agreement on scope before starting one, and before spending money.

## Find ideas

1. Read `product.md`, `experiments.md`, `decisions.md` and `context.md` in `.devcenter/` when present. Reopen a rejected idea only with new evidence.
2. Use the product on a real task with made-up data. Note the steps, the result and the friction. If you can't run it, say what you inferred from code.
3. See how direct competitors and unrelated products solve the same problem. Link sources.
4. Come up with genuinely different answers, including the best improvement to today's approach, a fresh start and one long shot. Keep at most three to put against today's version.

## Compare

Judge each idea on the end result, how many people it helps and how often, and how easy and enjoyable it is. Keep effort, migration cost and what users lose separate from the benefit, and give the strongest case against your favorite. If nothing clearly beats today's version, say so and stop.

When prototyping, give every option the same task and data, and test the riskiest assumption first. Try each one yourself and fix or drop anything you wouldn't be proud to show. Label mocks. A mock can test an interaction, but it can't prove the quality of output it doesn't produce.

## Show one decision

Lead with today beside the recommendation: what changed, why, and one question. Show the real result people care about, such as the finished video.

> Today you scrub through each take. In B you can audition the same line across takes.
> I'd keep B for picking a read. Would you miss seeing the timeline while you choose?

For prototypes and builds, make one private HTML page with the options side by side, playable or with before and after captures. Check that Brandon can open it from his machine. Put sources, rejected ideas and gaps in collapsed details.

One PR per outcome, never a string of small ones. Pause new builds when three PRs are waiting for his review.

After a prototype or build, record what was tried and why it won or lost in `.devcenter/experiments.md`, and preferences Brandon confirmed in `.devcenter/product.md`. Keep his actual feedback separate from your guesses.
