---
name: frontend-design
description: Design judgment and an anti-slop review for visual UI work, including websites, landing pages, web apps, dashboards, components, mockups, design concepts, visual polish, UI copy, and design critiques. Use whenever designing, building, restyling, or reviewing an interface, alongside the project's design system or the slate-design-system skill. Keeps the result from looking generic, templated, or AI-generated.
---

# Frontend design

The goal is an interface that looks designed for this product and audience, not assembled from the patterns every generator reaches for. Everything below is a quality default, not a ban. A listed technique is fine when the content, an established design system, or Brandon calls for it; it's wrong when it shows up by habit. Don't overcorrect into plain, gray, sparse pages with no personality. Restraint means every element earns its place, not that nothing gets to be bold.

## Precedence

1. Brandon's explicit direction.
2. The project's existing design system, brand, and component conventions. Work inside them; this skill then governs composition, copy, and the review, not tokens.
3. The slate-design-system skill, when it's installed and the project has no system of its own. Slate owns tokens, components, and voice; this skill owns judgment and the review.
4. Otherwise, pick a direction yourself as described below.

## Before building

- Pin down who it's for, what they need to do or learn, and what the real content is. Pull copy, data, and imagery from the repo or ask Brandon. Where none exists, mark placeholders visibly (`[TODO: real customer quote]`) instead of inventing them.
- Write the visual direction down in a sentence or two: type, color, density, shape language, and the one thing that makes it memorable. Derive it from the brand, audience, and content, not from the last landing page you saw. Everything after follows that direction; don't mix unrelated trends.
- Let the content decide the structure. A section exists because the content needs it, not because landing pages usually have one (logo strip, three features, testimonials, FAQ, closing CTA).
- When asked for several concepts, make them differ in identity, composition, and approach (editorial vs. data-dense vs. image-led), not palette swaps of one template.

## Principles

- Build hierarchy from composition, typography, and spacing first. Add borders, backgrounds, shadows, or color only when spacing and alignment can't express the relationship.
- Every decorative element needs a defensible purpose. If it fills space or makes the page look sophisticated, cut it. Effects and animation never make up for weak content.
- Simple is not the same as generic minimalism. One or two distinctive choices in type, color, layout, or imagery make a design memorable; a dozen competing ones make noise.
- Keep one visual language across every screen: the same spacing scale, radii, type roles, and interaction patterns.
- Responsive layout, semantic HTML, keyboard navigation, visible focus, contrast, reduced motion, and hover, focus, active, disabled, loading, empty, and error states are baseline requirements, not polish.
- Animation communicates state, relationships, or feedback. No obligatory scroll reveals.

## Defaults to break

Each of these is a tell when it appears by default. Use one only when you can say why this content needs it.

Layout and components:
- The interchangeable landing page: centered hero with an announcement pill, headline, and two CTAs, then centered heading plus card grid, repeated.
- Rows of three identical feature cards, icons in colored rounded squares, bento grids that don't organize anything.
- Cards for everything, cards inside cards, borders and dividers around every group.
- Tags, pills, badges, and status dots that carry no information.
- Decorative fake product chrome: dashboards, terminal windows, code snippets, diagrams, previews. Invented system statuses, breadcrumbs, or engineering jargon.
- Floating pill-shaped nav. Unmodified component-library styling (stock shadcn, MUI, Bootstrap).
- Empty space that does nothing, and redundant sections that repeat what an earlier one said.

Visual effects:
- Gradient backgrounds and gradient text, above all the purple-to-blue "tech" gradient.
- Neon glow, colored shadows, blurred floating orbs, glassmorphism, heavy transparency.
- Oversized radii and squircles on everything.
- Dot-grid, graph-paper, noise, grain, dither, or ASCII-art backgrounds.
- Abstract shapes, wireframe or generic 3D graphics, overbuilt illustrations and diagrams.
- Many shades and opacity steps of one color instead of a few deliberate ones.
- An icon or arrow on every item. Parallax, cursor effects, scroll-triggered everything.

Typography:
- A face chosen because it's fashionable right now (Instrument Serif and its successors). Choose type for brand, content, readability, and personality.
- Eyebrow labels over every heading, ALL-CAPS labels and subtitles, "01 / ABOUT" numbering.
- Heavy italic emphasis, aggressive negative tracking, a period on every headline, oversized headlines with forced line breaks.
- Monospace for nontechnical content.
- Tiny low-contrast secondary text, and more sizes and weights than the hierarchy needs.

Copy (the global writing rules apply too):
- Template lines: "Not just X. It's Y.", "Where X meets Y.", "Built different.", "Unlock your potential.", "Elevate your experience.", "Empowering businesses to thrive.", "At the intersection of creativity and technology."
- Three-part slogans ("Seamless, scalable, and secure"), buzzwords, superlatives, unsupported claims.
- Invented statistics, testimonials, client logos, or other credibility signals.
- Copy that would fit any company, and explanations repeated across sections.
- CTAs that don't say what happens next: "Get started" where "Create a free workspace" is possible.

Write short, concrete, natural sentences about what this product or organization actually does.

## Review before calling it done

Render it and look at it at the relevant widths (at least desktop and mobile), then answer honestly:

1. Swap the logo and a few words: could this belong to almost any company?
2. Does each section do a distinct, necessary job?
3. Is anything here only because generated designs usually have it? Check the list above.
4. What can go without losing information, function, or personality? Remove it.
5. Is the hierarchy clear without leaning on decoration?
6. Is the copy specific, credible, and concise?
7. Does it hold up at every relevant screen size, from the keyboard, and in every state?
8. Does it read as one intentional design rather than familiar components assembled?

Fix what fails before reporting. In the report, state the visual direction in one line and name any listed pattern kept on purpose, with its reason.
