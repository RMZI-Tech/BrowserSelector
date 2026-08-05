# Browser Selector

A minimal macOS default-browser app with a cmd-tab-style picker.

Set it as your default browser. When any app opens a link, you choose among installed browsers. The last choice for each **source app + link host** pair is remembered and highlighted next time.

**License:** [GNU GPLv3](LICENSE)

## Requirements

- macOS 14+
- Xcode / Swift toolchain (`xcode-select --install`)

## Build & install

```bash
./scripts/build.sh
```

Builds `dist/Browser Selector.app` and copies it to `/Applications`.

(`SKIP_INSTALL=1 ./scripts/build.sh` to skip the Applications copy.)

## Set as default browser

1. **System Settings → Desktop & Dock → Default web browser → Browser Selector**
2. Click any http/https link from Slack, Mail, Notes, etc.

## Usage

| Key | Action |
|-----|--------|
| ← / → (or ↑ / ↓ / Tab) | Move selection |
| ⏎ | Open in highlighted browser |
| 1–9 | Open in that numbered browser |
| esc | Cancel |

Memory key: `sourceAppBundleID|hostname` (e.g. Slack → `github.com` always highlights Chrome if that was last chosen).

## Notes

- Source app detection uses the Apple Event sender PID when available; otherwise falls back to the frontmost app.
- Browser list comes from Launch Services handlers for `https:`, filtered to likely browsers.
- No rules engine, profiles, or extensions — just the picker + memory.

## License

Copyright (C) 2026 RMZI.tech / Robert Alan Ramsay

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

See [LICENSE](LICENSE) for the full text.
