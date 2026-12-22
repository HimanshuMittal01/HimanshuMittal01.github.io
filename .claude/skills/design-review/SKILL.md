---
name: design-review
description: Reviews the design of this Eleventy site — builds it, screenshots every page in light and dark at desktop and phone widths, then judges what changed against the site's own design rules and reports findings. Use when asked for a design review, to check how a visual change looks, or before committing changes to templates, CSS, or page copy.
---

# Design review

## Run it

```bash
.claude/skills/design-review/scripts/shoot.sh "$SCRATCHPAD/design-review"
git diff --stat && git diff
```

Then **look at the images** with the Read tool — desktop light for all four pages
first, then phone light, then dark for anything the diff touched. A review written
without opening the screenshots is worthless; say so rather than guessing.

Three sizes per page per theme:

- `-fold-` (1440x900) — a real window. **Judge vertical rhythm and spacing only
  here.** Section padding is `vh`-based, so the tall shots inflate every gap and
  will look like there are huge empty bands that no visitor ever sees.
- `-desktop-` (1440x2600) — for sweeping content that sits below the fold.
- `-narrow-` (500x3000) — reflow.

Long pages are cut at the bottom of the shot; don't claim anything about what is
below it.

Screenshots come from Zen (headless, throwaway profile), falling back to Chrome or
Playwright's Chromium; set `SHOOT_BROWSER` to force one. The narrow set is 500px —
the floor headless Chrome honours, kept for every browser — so it catches reflow
but is not a real phone. Anything below 500px, or any touch behaviour, has to be
checked in a real browser; don't report a phone finding from these images.

## The rules this site is held to

These are decisions already made. A finding is a place the site breaks one of them,
not a place it differs from a generic "good design" checklist.

1. **Evidence, not assertion.** No line tells the reader what to conclude. A page
   states the thing and lets the reader draw the inference — no "passionate about",
   no summary line explaining a list that speaks for itself. **Exception: the
   homepage hero intro.** Himanshu writes it himself, in his own voice (modelled on
   Linus Lee's thesephist.com), and "I love building" there is his deliberate
   choice. The same goes for `/philosophy/`, his personal essay (no post sign-off
   there, by his choice). Don't flag the wording of either; hold every other page
   to the rule.
2. **It never asks for anything.** No hire-me, no contact form, no contact section.
   The hero's two buttons (See projects, filled; Philosophy, outlined) are navigation, not asks.
   The footer is one line, "Best way to reach me is email.", then the icons; that
   line is the ceiling.
3. **No furniture.** No section numbering, no label repeating the word the reader
   just clicked in the nav, no teaser strip standing in for a longer list.
4. **Two families, no third.** `--font-family` (Outfit) for UI and body,
   `--font-serif` for headline claims and post titles.
5. **One accent.** Links are ink and reveal `--accent` on hover. No second accent,
   no gradient, no shadow used as decoration.
6. **No placeholder media.** Cards render without a media plate until a real asset
   exists. Never stand in a grey box or stock image.
7. **No thumbnails in post lists.** Text only. A lead image inside a post body is fine.
8. **One `<h1>` per page**, and it is the page's real claim, not a repeated label.
9. **Cues end sections.** `All projects →`, `← Back home` sit after the list, one
   per section.
10. **Both themes are first class.** Every colour is a token defined in `:root` and
    `:root.dark-mode` in `index.css`. A hard-coded hex in a component is a bug.
11. **Phone: no horizontal scroll**, nothing clipped, tap targets not colliding.

## What to report

Ordered worst first, each as one line:

`file:line — what's wrong — what to do instead`

Then two or three sentences on how the page reads as a whole: what a stranger
takes away in the first five seconds, and whether that is the intended claim.

Say plainly when something is fine. An invented nitpick costs more than a missed
one here — the site's whole design is subtraction, so a reviewer who manufactures
work to justify the review is pushing it in exactly the wrong direction.
