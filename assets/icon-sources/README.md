# NepalKit icon sources

The Patro icon, exported from the design: a calendar page on crimson showing
पुष १ in Devanagari (text as outlines).

- The app icons are the exported PNG sets: `NepalKit/Assets.xcassets/AppIcon.appiconset`
  and the Watch's `AppIcon.appiconset`. The menu bar glyph is `MenuBarIcon.imageset`
  (template). The site uses the exported web set in `site/`.
- `AppIcon-macOS.svg`, `AppIcon-watchOS.svg` and `MenuBarTemplate.svg` are the
  vector masters; `appearances/` shows the default, dark, clear and tinted looks.
- `layers/` are the Icon Composer layers (background, page, date). The Dock's
  live date draws the background and page layers (DockBackground, DockPage)
  and sets the month and day as text on the same grid.
