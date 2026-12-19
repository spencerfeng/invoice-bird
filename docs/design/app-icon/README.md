# Invoice Bird app icon (concept D2, "Carried on top")

Layers for Icon Composer, numbered back to front. Each is a 1024×1024 SVG with no background and no effects; Icon Composer adds the Liquid Glass shine, shadow and the dark, clear and tinted looks.

| File | What it is | Suggested group |
| --- | --- | --- |
| 1-page.svg | White invoice page with the teal folded corner | Group 1 (back) |
| 2-details.svg | $ coin, line items, amount column, total | Group 1, above the page |
| 3-bird.svg | Origami bird with a dark teal outline | Group 2 (front) |

## Background (set in Icon Composer, not in the SVGs)
- Default (light): linear gradient, top #2DD4BF to bottom #0F766E.
- Dark: linear gradient, top #1B2230 to bottom #0B0F16.
- Mono (clear and tinted): let Icon Composer make it from the layers; check the $ coin and total bar stay visible, and mark the page white and the details grey if needed.

## Steps
1. Open Icon Composer, File > New, drop the three SVGs in, in this order.
2. Put 1 and 2 in one group and 3 in a second group so the bird gets its own depth.
3. Set the backgrounds above for Default and Dark.
4. Save as `AppIcon.icon` and add it to the app target in Xcode (it replaces the AppIcon asset).

preview-light.png and preview-dark.png show the flat artwork with the rounded mask, for reference only.

The app uses these layers in `InvoiceBird/Resources/AppIcon.icon` (copies in its `Assets` folder). Change the artwork here, then copy it there or open that document in Icon Composer.
