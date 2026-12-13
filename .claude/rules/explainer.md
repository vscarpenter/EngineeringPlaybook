---
paths:
  - "docs/explainer.html"
---

# Explainer HTML rules

- Never put bare text beside an element inside a grid container. Each becomes its own grid item, and the text lands in the narrow column. Position the marker, or wrap the content.
- Besley's tabular zero ignores the weight axis. Drop `tabular-nums` where a "0" appears in Besley.
- Native `scroll-target-group` maps the end of a page proportionally, so short final sections light up early. Use an `IntersectionObserver` on the viewport's middle band.
- A scroll-scrubbed animation can rest half finished. For a mark or reveal, trigger a timed animation once on entry.
- Anything drawn with `background` vanishes under `forced-colors: active`. Check figures and selected states, not only text.
- Automated Chrome windows throttle frames. A mid-animation screenshot is not proof of a stuck animation. Capture again without scrolling.
- macOS `/usr/bin/tidy` dates from 2006 and rejects HTML5 elements. Validate HTML with a parser check, not with `tidy`.
