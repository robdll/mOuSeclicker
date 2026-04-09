# mouseclicker

Small macOS CLI that performs repeated left-clicks at a fixed screen position on a timer (defaults: 3 clicks every 60 seconds).

## Requirements

- macOS 13 or later
- Swift 5.9+ (Xcode or Command Line Tools)

## Build

```bash
swift build -c release
```

The binary is at `.build/release/mouseclicker`.

## Usage

Capture the current cursor position after a 5-second countdown:

```bash
.build/release/mouseclicker --capture
```

Use explicit coordinates (x from the left, y from the **top** of the **main** display, in points):

```bash
.build/release/mouseclicker --x 400 --y 300
```

Common options:

| Option | Description |
|--------|-------------|
| `-i`, `--interval` | Seconds between click bursts (default: 60) |
| `-c`, `--clicks` | Clicks per burst (default: 3) |
| `-g`, `--gap` | Seconds between clicks in a burst (default: 0.05) |
| `--raw-quartz-y` | Disable vertical mirroring for `CGEvent` if clicks land on the wrong edge |

Stop with **Control+C**.

Full help:

```bash
.build/release/mouseclicker --help
```

## Accessibility

The app that **launches** the tool (Terminal, iTerm, Cursor, etc.) needs **Accessibility** permission: **System Settings → Privacy & Security → Accessibility**.

## License

Use at your own risk. Synthetic input can interfere with other software; only use on systems you control.
