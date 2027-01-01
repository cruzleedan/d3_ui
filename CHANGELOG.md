# Changelog

## Unreleased

- **Labels are read once by screen readers** in `D3Card`, `D3PosterCard`, `D3Chip`,
  `D3HyperlinkButton`, `D3Avatar`, `D3DropdownField`, `D3DateField`, `D3TimeField`,
  `D3DecimalField`, `D3Checkbox`, `D3Radio`, the calendar's days, `D3ExpandingFab`'s
  actions, `D3PhotoGallery`'s add tile, and Cancel/confirm in `D3Screen`,
  `D3BottomSheet` and `D3FormSheet`. Also:
  - A labelled `D3Checkbox` or `D3Radio` is one stop instead of two.
  - Required dropdown, date, time and decimal fields say "required", as
    `D3TextField` does, instead of reading the asterisk.
  - `D3DecimalField`'s label is on the editable itself.
  - `D3SectionHeader`'s `trailingSemanticsLabel` names the trailing button, which
    had no label, instead of the whole header.
- **`D3Button` is read once by screen readers:** the visible label no longer adds
  a second copy of the button's label ("Save, Save" before). Icon-only, loading
  and `semanticsLabel` buttons are read as before, also once.
- **`D3ListTile` is read once by screen readers:** the row no longer labels itself with its title on top of the visible title text, so TalkBack said every title twice ("Dark mode, Dark mode"). A `semanticsLabel` now replaces the visible title and subtitle instead of being read before them. `D3NavBar` items likewise read their label once ("Home, Home" before).
- **Tonal `D3Card` text is readable:** the subtitle was drawn at 70% opacity,
  about 3.3:1 in light and 4.3:1 in dark with the default palette. The title and
  subtitle now share one colour that is at least 4.5:1 on the tonal fill, also
  with a custom palette (WCAG 1.4.3). Elevated cards are unchanged.
- **Popups are flat:** `D3Menu`, the rich `D3Tooltip` bubble, `D3TextField`'s info popover and `D3ListScreen`'s sort and filter menus no longer cast a drop shadow (they were at elevation 3 / a 16 px blur). They use a tonal fill and the 1 px `outlineVariant` border. `D3AppTheme` now sets `popupMenuTheme`, `menuTheme` and `dropdownMenuTheme` the same way, so a raw `PopupMenuButton`, `showMenu`, `DropdownMenu` or `MenuAnchor` in an app is flat without restyling. The popup fill moved from `surfaceContainerHigh` (read as a grey, legacy menu) to `surfaceContainerLow`.
- **Every `D3Toast` with an action clears a FAB, not just `undo`:** `bottomOffset` now defaults to null, which lifts a toast that has an action by 64 dp and leaves one without at the bottom.
- **`D3Toast.undo` clears a floating action button:** it now sits 64 dp higher by default (`bottomOffset`, also on `D3Toast.show`). On a screen with a FAB the button covered the toast's Undo and took its taps, so Undo could not be tapped. Pass `bottomOffset: 0` on a screen with no FAB.
- **`D3ListScreen` sorting:** `sortOptions` (a list of `D3SortOption(label, compare)`, first entry is the default order) adds a Sort action to the title bar, before search. A non-default order is flat: `sectionBuilder` groups only apply in the default order. `onSortChanged` reports the chosen index.
- **`D3PhotoGallery`'s add tile** shows the caption "Add photo" under its plus.
- **Outlined `D3Chip` border reaches 3:1** (was `outline` at about 1.5:1, 0.5 dp),
  on the page and on card surfaces. An unselected Pass/Fail chip no longer fades
  into its card.
- **`D3InfoButton`** — a "?"/"i" icon button (48 dp) that opens a bottom sheet
  explaining the control beside it, so a non-obvious setting is documented where
  it lives. `D3InfoButton.show` opens the same sheet from your own control.
- **`D3Toast.undo`** — "Visit deleted · Undo" for reversible actions, up for
  6 s. Prefer it to an "Are you sure?" dialog whenever the action can be undone.
- **Off switches are visible:** `D3AppTheme` now sets a `switchTheme` whose
  unselected track outline and thumb are at least 3:1 against `surface`
  (WCAG 1.4.11); Material's default drew them in `outline` at about 1.5:1, so an
  off switch looked disabled. Selected and disabled switches are unchanged.
- **Contrast audit (Site Inspector WORK-0065):** the border of an enabled text,
  dropdown, date, time or decimal field is now at least 3:1 against `surface` and `surfaceContainerLow`
  (WCAG 1.4.11); it was `outline` at about 1.5:1. It is computed with
  `d3EnsureContrast`, so custom palettes get it too. Cards, dividers and the
  rest of the system keep the quiet `outline`. `onSuccess` and `onWarning` in the
  light palette are now `neutral900` (about 7:1 on the green and amber fills,
  from 2.5:1 and 2.2:1). `success` and `warning` themselves are unchanged: as
  text on a light surface they still need `d3EnsureContrast` at the use site.
- **Empty fields no longer look disabled:** an idle (empty, enabled) `D3TextField`,
  `D3DropdownField` and `D3DateField` fill with `surface` instead of
  `surfaceVariant`. Only disabled and read-only fields keep the grey fill, so grey
  now means unavailable. Visible in screenshots and golden images of empty forms.

- **`D3Screen` Cancel and Back respect `PopScope`:** both now call
  `Navigator.maybePop`, so a screen that guards unsaved edits with
  `PopScope(canPop: false)` is asked before Cancel closes it. Unguarded screens
  pop as before.
- **Light-theme contrast (WORK-0097):** `onSurfaceVariant` is now `#556376` (was
  `#64748B`) and `onErrorContainer` `#B91C1C`, so secondary text and tonal labels
  reach 4.5:1 on every surface step; `onPrimaryContainer` is `#3F4FA5` in light and
  `#93AEFF` in dark. `primary` is unchanged. **`D3SegmentedControl`**'s selected
  fill is now opaque (the translucent fill let the thumb's shadow through and the
  label read at 2.6:1 in light). `D3Radio` docs say to start-align a `Column` of
  radios.

- **`D3ScreenAction.icon`** buttons in the app bar are now at least 48 dp wide
  (they were 38 wide), so adjacent icons are no longer easy to mis-tap. The
  glyph size is unchanged; each icon takes about 10 dp more of the bar.

- **`D3SegmentedControl`** no longer overflows when its segments are wider than
  the space it is given (a narrow parent or large text): a control that is not
  `expand`ed now scrolls sideways instead, centred when it fits. Each segment is
  a 48 dp square at least. The tests that described the previous ink-based
  structure now describe the sliding control: 48 dp segments, and a held press
  that paints, in place of an ink-splash check.

- **`D3SegmentSwitch`** is a compact two-option switch with both labels visible
  ("Snore | Not snore"), for a choice on one row of a list. The pill is 32 dp tall
  with 48 dp touch halves, and screen readers get one button per option in a
  mutually exclusive group.

- **`D3MenuPill`** shows the current choice of a single-choice setting and opens a
  menu of the others, styled like the filter pill of `D3ListScreen`. `D3ListScreen`
  gains `leading` (for a root list with no back button), `subHeaderLeading` (a
  control such as a sort pill, opposite the filter pill) and `listHeader` (a
  banner or hint between the sub-header and the list). The filter pill is
  announced as a button ("Filter: All"), its text uses the full-strength role for
  4.5:1 contrast in the light theme, and it no longer touches the screen edge.

- **Accessibility:** `D3Button.icon` now requires a non-empty `semanticsLabel`;
  update icon-only button call sites when upgrading. `D3ExpandingFab` announces
  its open and close actions and exposes its expanded state. The Patterns
  showcase intro is shorter so the live example appears sooner.

- **Form fields** default to compact density (40 dp painted surface, minimum
  48 dp touch row) across text, decimal, dropdown, date, time, and OTP inputs.
  Theme input tokens can opt back into regular height, and `isCompact` can
  override density per field or button. Standard and split buttons use the
  same theme density. Text fields also add explicit `warningText` and real
  filled styling.
  Borders stay 1 dp by default without focus layout shifts; multiline slots
  align with the first line, and leading/trailing padding resolves separately.
- **Accessibility and feedback** improve field contrast, focus indication,
  reduced-motion behavior, named keyboard-operable clear/password controls,
  and label semantics. Disabled password controls are inert, success messages
  render, submit-only validation waits for submission, and reaching the
  character limit no longer shows an error.

- **Fix** `D3Screen`'s compact title bar drew the title over wide trailing
  actions (a status label, or any action at a large text scale): the title was
  inset a fixed 56 dp on each side whatever the actions' width. The bar now lays
  out with `NavigationToolbar`, so the title stays centred when it fits and
  otherwise sits between leading and trailing, ending in an ellipsis.
- **Fix** `showD3CalendarPicker` (and `D3DateField(useD3CalendarPicker: true)`)
  cut off the last week of the month on phone-width dialogs. The month grid was
  sized for 40 dp rows while its square cells are a seventh of the grid's width
  (about 44 dp), so the last row didn't fit. The grid now takes its height from
  its width. Tests open a five-week and a six-week month at phone width and pick
  the 31st.
- **Fix** `D3TextField` ignored a new `initialValue` after its first build, so a
  form that loads its data a frame later (such as `SchemaForm` seeded after the
  first build) showed an empty field. It now picks up a changed `initialValue`,
  except while the field has focus or when you pass your own `controller`, and
  the update doesn't fire `onChanged`. It also no longer resets typed text to
  `initialValue` when the theme or another inherited dependency changes. Tests
  cover all three cases.
- **Fix** `D3NavBar` items sat at the left edge of their cells instead of the middle
  (a regression from the 48 dp tap-target change: a `Stack` aligns a loosely sized
  child top-left). They are centred again; a test checks each item against its
  share of the bar.
- **Showcase** the engine (`canvaskit.wasm`, 2 MB) now lives in
  `canvaskit-<hash>/`, a name that changes with the engine, so a host can cache it
  for a year as immutable without ever serving an old wasm to a new app. The
  build script renames the folder and updates the page and loader.
- **Showcase** faster first load: the bundled Roboto fonts are subset to Latin and
  unhinted (811 KB down to about 120 KB, and hosts send fonts uncompressed), the
  unused Light weight is gone, the first frame no longer waits for the code
  highlighter (code shows plain, then in colour), the two large downloads are
  preloaded, and the splash has a progress bar. First-load transfer is about
  3.3 MB, from about 4.0 MB.
- **Showcase** text size: an "Aa" control (rail, and the app bar on a phone)
  mimics the device's font-size setting from 85% to 200%, so every component
  and label can be seen at larger system text sizes. It scales the page,
  dialogs, sheets and toasts, leaves the showcase's own controls readable, shows
  a "Text size N% / Reset" pill while on, and is in the address as `?text=1.5`.
- **Fix** large system text in compact controls: `D3NavBar` labels wrap to two
  lines (and stop growing at 1.5x) instead of being cut to one; `D3SegmentedControl`
  grows taller and wraps a label to two lines; `D3QuantityStepper`'s number stops
  growing at 1.5x so it no longer overflows its 48 dp pill.
- **Fix** long text and large system text size: field labels (`D3TextField`,
  `D3DateField`, `D3DropdownField`) wrap instead of overflowing, `D3Chip` and
  `D3SplitButton` ellipsize a long label inside their width, and `D3Button`
  wraps its label (up to 3 lines) when the text scale is above 1.3 instead of
  cutting it. `test/audit/text_scale_audit_test.dart` checks 40 widgets at text
  scales 1 to 3 with long strings.
- **Fix** tap targets and ripples: every tappable widget now has a tap region of
  at least 48 x 48 dp even where its visual is smaller (`D3Button` xs/sm/md and
  icon-only, `D3Chip`, `D3HyperlinkButton` (new `inline` opt-out for links in
  running text), `D3ScrimIconButton`, `D3SplitButton` segments, the nav bar
  centre action, `D3ListTile`, `D3Card` and `D3ExpandableSection` headers when
  tappable). The new `D3PaddedTapTarget` does this without changing the visual.
  Text and decimal fields focus from anywhere in their box. Ripples are confined
  to the visible shape: `D3Chip` is now a pill-shaped Material, `D3NavBar` items
  ripple inside the pill, and `D3QuantityStepper` stays inside its pill.
  Layout: `D3Button` xs/sm/md now occupy 48 dp of height. `test/audit/` holds
  asserting audits for both.
- **New widgets** (mobile first, from the theme's tokens, 48 dp targets, text
  scale 1.5, reduced motion): `D3Rating` (display with half stars and input with
  tap, drag and keyboard), `D3OtpField` (one real text field behind the cells, so
  paste and SMS autofill work), `showD3TimePicker` and `D3TimeField` (a wheel
  time sheet and its field), `D3Menu` and `D3MenuButton` (anchored, flips to stay
  on screen, keyboard), and `D3Tooltip` and `D3InfoTip` (hover, focus,
  long-press; tap-to-open for touch).
- **New widgets** (mobile first, all from the theme's tokens): `D3Banner` (a
  persistent inline message, four variants, action and dismiss),
  `D3ProgressBar` and `D3ProgressRing` (determinate and indeterminate),
  `D3Badge` (count, dot, label) and `D3BadgeAnchor` (overlay on any widget),
  `D3Slider`, `D3QuantityStepper` (hold to repeat) and `D3ActionSheet` (a bottom
  sheet of thumb-sized actions with destructive and selected rows and a
  separate Cancel). Touch targets are at least 48 dp, text scales to 1.5, and
  motion stops under reduced motion.
- **Fix** `D3Dialog` on phones: buttons are at least 48 dp tall (inline were
  about 36, stacked 46); the body scrolls with the actions pinned, so long text,
  large text scale or landscape no longer overflow; inline actions wrap instead
  of overflowing; the destructive button's label uses `onError` (white on the
  dark theme's salmon `error` was about 2.5:1); title 17 sp and message 14 sp;
  the title is a header and the dialog names its route for screen readers;
  action order is stable.
- **Fix** `D3Toast`: the action and the dismiss button are 48 dp touch targets
  with ink (they were about 20 and 23 dp).
- **Fix** the search field in `D3DropdownField`'s bottom sheet (`D3DropdownMode.sheet`,
  `searchable`) was barely visible: its fill matched the sheet colour. It is now a
  `D3SearchBar`, which tints with `onSurface`, so it shows in light and dark (and
  gets the clear button).
- **Fix** `D3DecimalField`: `decimalPlaces` is now applied when the field loses
  focus (`5` becomes `5.00`, `5.` becomes `5.00`, a lone `.` is cleared); it only
  limited typing before. It also has the clear (✕) button the text field has,
  shown while focused with text (`showClearButton`, default true; clearing keeps
  the focus and reports 0.0). The button is shared as an internal
  `D3FieldClearButton`.
- **Fix** the clear (✕) button of `D3TextField` and `D3SearchBar` on desktop and the
  web: pressing it unfocused the field first, so on `D3TextField` the button
  vanished before the release and nothing was cleared. A press on the button now
  counts as inside the field (`TextFieldTapRegion`): the field is cleared and
  stays focused. The password visibility toggle benefits too.
- **New** `D3NavRail` (a vertical rail with the same `D3NavItem`s as `D3NavBar`,
  optional leading and trailing widgets, `extended` mode) and
  `D3WindowSizeClass` / `D3WindowSizeBuilder` (the Material 3 compact, medium and
  expanded classes, from the window or from the width a widget is given).
- **New** `D3SearchAnchor.useRootNavigator` (default true, as before): pass
  false in an app nested inside another so the search page stays inside it.
- **Fix** `D3BottomSheet` can be dragged with a mouse, trackpad or stylus (the
  handle was dead on desktop and the web).
- **Fix** tap feedback: `D3NavBar` items and centre action, `D3Screen` icon and
  text actions and Cancel, `D3SegmentedControl`, `D3HyperlinkButton`,
  `D3ScrimIconButton`, `D3PosterCard`, `D3SearchBar` (read-only) and `D3TabBar`
  now show an ink splash; `D3ListTile` and `D3Card` splashes are stronger.
- **Custom themes** — `D3ThemeSpec` builds a whole light and dark theme from a
  design-token JSON file; `D3ColorTokens.outlineVariant`, `D3StatusTokens`
  (`context.d3Status`) and `D3ShapeTokens` (`context.d3Shape`) let a brand
  restyle status colours, corner radii and the card outline. All optional; the
  defaults equal the previous fixed values.
- **Web** — `D3Avatar`, `D3PhotoCarousel`, `D3PhotoGallery` and `D3ImageViewer`
  no longer call `Image.file` in a browser (a local path that is really a URL
  shows via `Image.network`; anything else shows the error fallback).
- **Showcase** — the `example/` app builds for the web; `scripts/build_showcase.sh`
  produces a tarball for hosting.

## 0.2.0

- **New components**
  - `D3SplitButton` — primary action with an attached overflow-menu trigger
  - `D3ListScreen` — scaffolded list screen with search, filters, and a
    contextual action bar (CAB) for multi-select operations
  - `D3DateField`, `D3DecimalField`, `D3DropdownField` — themed form fields
    rounding out `D3TextField` for common structured-input cases
  - `D3FilterChipRow` — horizontal scrollable row of toggleable filter chips
  - `D3ExpandableSection` — collapsible content section with animated reveal
  - `D3ImageViewer` — full-screen pinch-to-zoom image viewer
  - `D3AdaptiveLayout` — responsive layout helper that swaps arrangements by
    breakpoint
- **D3Chip** — `backgroundColor`/`foregroundColor` overrides for the `filled`
  variant, e.g. to render status-colored badges (success/warning/error) on a
  filled background
- **Theming** — `D3AppTheme.light()`/`dark()` now accept `colors`,
  `inputTokens`, `buttonTokens`, and `extraExtensions` so apps can layer a
  custom palette and component tokens onto the base theme without replacing
  it wholesale
- **D3List**, **D3SearchAnchor**, **D3NavBar**, **D3Screen** — assorted
  enhancements and refinements (see component docs for details)

## 0.1.1

- **D3StatusChip** — added `onTap` callback parameter

## 0.1.0

Initial release.

- **Tokens** — color primitives + semantic tokens, spacing (4dp grid), border radius, motion (durations + curves), typography scale
- **Theming** — `D3AppTheme.light()` / `D3AppTheme.dark()`, `D3TokensExtension` ThemeExtension, `BuildContext` shortcuts (`context.d3Colors`, `context.d3ButtonTokens`, `context.d3InputTokens`)
- **Components**
  - Actions: `D3Button` (filled, tonal, outlined, ghost, danger; xs–xl sizes; loading/success/error states; icon-only variant)
  - Inputs: `D3TextField`, `D3NumericController`, `D3SegmentedControl`, `D3SearchBar`, `D3SearchAnchor`, `D3Toggle`, `D3Checkbox`, `D3Radio`, `D3Chip`
  - Navigation: `D3NavBar`, `D3Screen`
  - Surfaces: `D3Card`, `D3ListTile`
  - Display: `D3Avatar`, `D3EmptyState`, `D3List`, `D3Skeleton`, `D3Image`
  - Sheets: `D3BottomSheet`
  - Dialogs: `D3Dialog`
  - Feedback: `D3Toast`
