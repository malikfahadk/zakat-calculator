# Zakat Calculator (Flutter)

This app provides a Flutter Zakat workflow with:

- Three screens: Nisab, Assets, and Review
- Soft 3D icon-first interface: raised cards, big icon tiles,
  minimal text, large touch targets
- Silver-based and Gold-based visual standard selector
- Auto gold/silver rate: today's Pakistan sarafa rate is fetched on
  app open (SarafaRate JSON, free, no API key; gold = Karachi bazaar
  board rate, silver = association rate) and the nisab amount,
  valuation date, source, and 2.5% Zakat rate are auto-filled.
  Fallbacks: international spot converted to PKR, then the last
  saved rate (cache file). Manual editing always works.
- PKR asset and liability fields with two-decimal input validation
- Hijri-year switch
- Review edit links, back navigation, finish acknowledgement, and reset
- Pure Dart calculation service for net zakatable wealth and Zakat due
- Shared emerald/ivory theme and reusable layout widgets
- A separate Dart/Shelf backend in `backend/` for authentication, PKR
  calculations, and the optional Gemini assistant proxy

## Run

```bash
flutter pub get
flutter run
```

## Test

```bash
flutter test
```

## Main Files

- `lib/main.dart`: app entry point
- `lib/app_theme.dart`: centralized colors, spacing, icons, and Material theme
- `lib/app_widgets.dart`: shared header, step title, and action widgets
- `lib/zakat_calculator_screen.dart`: three-step workflow UI
- `lib/metal_rate_service.dart`: auto gold/silver rate fetching, parsing, and caching
- `test/widget_test.dart`: workflow and validation tests

The calculation domain is implemented in
`lib/zakat_calculation_service.dart`. It accepts the current PKR form values
and returns a typed result without requiring a network or database. The review
screen uses this service to display net wealth, nisab, eligibility, and Zakat
due.

Backend setup and API payloads are documented in
[`backend/README.md`](backend/README.md). The mobile UI fetches the
daily gold/silver rate itself and remains usable offline with the
last saved rate; the Gemini key must stay on the backend and must
never be shipped in the app.
