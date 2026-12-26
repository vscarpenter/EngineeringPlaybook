# Explainer repository link

- [x] Link the explainer header directly to the [repository](https://github.com/vscarpenter/EngineeringPlaybook).
- [x] Check keyboard access, responsive layout and the existing theme control.
- [x] Capture the [mobile](mobile.png) and [desktop](desktop.png) layouts for review.

## Review

The new header test failed on the previous page, which linked only to individual files. It passed with the native “View on GitHub” link. All 91 Python tests and 94 checks per shell passed locally. Chromium verified the destination, keyboard navigation, both themes at six widths, 200% zoom at four widths and link visibility without JavaScript.

## Resuming From Here

The owner approved opening a PR only. Leave the change unmerged. If a merge is authorized later, verify the header link on the [live explainer](https://engineeringplaybook.vinny.dev/) after Pages publishes it.
