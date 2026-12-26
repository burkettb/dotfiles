---
name: product
description: "Use for /product or when Brandon asks for product discovery, reinvention or a v2 sprint. Find, prototype and compare new features and easier, more enjoyable ways to use a product. Use /hunt for bugs, /drain for approved tasks and /panel to grade an existing artifact."
---

# Product

Pick a task people care about. What could they do tomorrow that's hard, tedious or impossible today?
Aim for a change they'd notice in one side-by-side comparison.

## Set the scope

Run only on request. Never schedule it. Match `/product [explore|prototype|build] [focus]` or plain language to the scope Brandon gave you.

- **Explore** by default. Stay read-only. Compare ideas in chat. No files, tickets or memory writes.
  For quick ideas, work solo and skip the full review. Lead with a few concise directions and one
  recommendation. Stop there without delegating or scoring.
- **Prototype** competing ideas locally. Give each one a runnable path. Stop at the comparison.
- **Build** within the agreed scope. If Brandon already picked a narrow change, skip competing concepts
  and scoring. Implement it and test against today's flow. For a larger build, agree on a short spec first.

Default to one journey. Divide the time and usage budget among research, experiments and review.
Reserve time for checks and handoff. Cut weaker ideas first. Don't start paid work without approval.
Reconcile active work, branches, commits and PRs across participating machines before assigning work.
Pause new builds at three PRs awaiting Brandon's review.
Pick one owner per experiment and one writer per worktree. Flag anything you couldn't verify.

## Start with today's experience

In private `.devcenter/`, read `product.md`, `experiments.md`, `decisions.md`, `context.md` and relevant tasks when present.
Identify the user, goal, constraints and what success looks like. Revisit a rejection only with new evidence.

Run the current product. Complete the task with synthetic fixtures and capture the starting state,
steps, result and friction. Pick a measure that matters, like time to a usable first cut.
If you can't run it, label what you inferred from code and leave measurements unknown.

Research how direct competitors and products in adjacent fields solve the same problem today.
Link primary sources inline, like demos, docs or release notes. Date each observation and explain what might transfer.
Separate observations from hypotheses. Missing documentation doesn't prove a competitor lacks a feature.

## Try different answers

Give independent workers the same task and constraints before sharing ideas. Explore a new capability,
a different interaction, what could disappear entirely and a wildcard borrowed from another field.
Ask what each unlocks, who benefits and what could prove it wrong. Combine duplicates.
Keep today's flow plus at most three distinct challengers. Leave room for a surprising long shot.

Compare the shortlist before investing in code. Have independent reviewers try anonymously labeled options
in shuffled order, including today's flow. Withhold authors, pitches, your preference and other scores.
In explore, use comparable walkthroughs. Label any solo assessment or limits to blinding.

If the evidence is too thin to rank the options, skip scores and rankings. Say what to test next.
Otherwise, rate each criterion 0–10 and explain what evidence supports each score.
Multiply by weight, sum and divide by 10 for a score out of 100.

| Criterion | Weight |
| --- | ---: |
| Impact on the primary task | 25 |
| Reach and frequency | 15 |
| Product fit | 15 |
| Usability | 15 |
| Novelty | 10 |
| Evidence | 10 |
| Cost to build and maintain (higher is easier) | 10 |

Show confidence, disagreements and the strongest case against the favorite.
If nothing beats today's experience by enough to justify the tradeoff, recommend keeping it and skip the build.

For prototype or build, make the two strongest contenders runnable on the same task, fixtures and starting state.
Keep experiments isolated. Mark mocks. Repeat the blind comparison with working demos and observed results.
In build, integrate only the winner. Run up to three rounds of testing the journey, independent critique
and revision. Stop early if gains stall or the premise fails. Recheck the final version against the baseline,
run relevant project checks and review the diff.

## Show one decision

Lead with today's experience beside the recommendation, what changed, why and one question.

> Today you scrub through each take. In B you can audition the same line across takes.
> I'd keep B for picking a read. Would you miss seeing the timeline while you choose?

For prototype and build, create or update one private, self-contained HTML comparison. Embed playable demos
or put working links beside embedded before/after captures. Verify Brandon can try both from his machine.
Keep sources, scores, rejected ideas, checks and gaps under expandable details. Link the report once.

When writing is in scope, record dated outcomes and reasons in private `.devcenter/experiments.md`.
Keep Brandon's actual feedback separate from inferences. Carry confirmed preferences into `.devcenter/product.md`.
Recheck owners, machines, paths, branches, SHAs, PR links and unfinished work for the handoff.
Keep experiments local. Only the coordinator may publish with explicit authorization.
Use one cohesive PR per outcome. Recheck the review queue before opening one. Never exceed three awaiting review.
