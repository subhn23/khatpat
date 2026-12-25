# Khatpat (खटपट)

A flip clock with no ads, accounts or paid features. The Android app works
offline.

**Try it in your browser: <https://subhn23.github.io/khatpat/>**

Built with Flutter, the widgets of `../sutra_ui` and visilearn's retro colours.
The clock face is set in Oswald (SIL Open Font License, see `assets/fonts`).

## Now
Hours and minutes on flip cards, seconds, day and date, light and dark themes,
seven card colours, 12 or 24 hour time, screen kept on, and a small shift every
minute to protect the screen.

A world clock with any number of cities (time zone rules ship in the app), a
countdown timer and a Pomodoro, with any number of tags and today's minutes per
tag.

Reminders, once or weekly. Countdowns and reminders use the system alarm, so
they notify while the app is closed (not after a force stop). White, pink and
brown noise and rain are generated on the phone and play while the app is in
front. Settings, cities, tags, history and reminders can be saved to a file and
restored; the file is plain JSON and not encrypted.

## In the browser
The web version has a full screen button (not on iPhone Safari). A web page
cannot ring once it is closed, so timers and reminders ring only while it is
open. Your data stays in that browser.

## Later
System screensaver and home-screen widgets.

## Run
Khatpat uses [sutra_ui](https://github.com/subhn23/sutra_ui) from the folder next
to it, so clone both side by side:

```bash
git clone https://github.com/subhn23/sutra_ui
git clone https://github.com/subhn23/khatpat
cd khatpat
flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64
flutter run -d chrome
tool/publish_web.sh   # web build to GitHub Pages
```

## Author
[Subhendra Satapathy](https://subhendra.com)

## License
Apache License 2.0, see `LICENSE`. The Oswald font is under the SIL Open Font
License, see `assets/fonts/OFL-Oswald.txt`.
