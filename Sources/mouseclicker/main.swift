import AppKit
import CoreGraphics
import Foundation

/// Converts a point measured from the top-left of the main display to Quartz (bottom-left) global coordinates.
func quartzPointFromTopLeft(x: CGFloat, yFromTop: CGFloat) -> CGPoint {
    guard let screen = NSScreen.main else {
        return CGPoint(x: x, y: yFromTop)
    }
    let frame = screen.frame
    let yQuartz = frame.maxY - yFromTop
    return CGPoint(x: frame.minX + x, y: yQuartz)
}

/// Screen whose `frame` contains `point` (global, bottom-left origin). Falls back to main.
func screenContainingMouse(_ point: CGPoint) -> NSScreen? {
    if let hit = NSScreen.screens.first(where: { $0.frame.contains(point) }) {
        return hit
    }
    return NSScreen.main
}

/// `NSEvent.mouseLocation` and manual Quartz math use bottom-left global Y (up = larger Y).
/// On some macOS releases, `CGEvent.mouseCursorPosition` behaves as if Y were mirrored within
/// the display, so clicks land at the wrong vertical edge. Mirroring within the screen that
/// contains the point corrects that. On by default; use `--raw-quartz-y` if clicks become vertically wrong.
func cgEventMouseCursorPosition(globalQuartz point: CGPoint, mirrorYWithinScreen: Bool) -> CGPoint {
    guard mirrorYWithinScreen,
          let screen = screenContainingMouse(point) ?? NSScreen.main
    else {
        return point
    }
    let f = screen.frame
    return CGPoint(x: point.x, y: f.maxY + f.minY - point.y)
}

func performClick(at point: CGPoint) {
    let source = CGEventSource(stateID: .hidSystemState)
    guard let down = CGEvent(
        mouseEventSource: source,
        mouseType: .leftMouseDown,
        mouseCursorPosition: point,
        mouseButton: .left
    ),
        let up = CGEvent(
            mouseEventSource: source,
            mouseType: .leftMouseUp,
            mouseCursorPosition: point,
            mouseButton: .left
        )
    else { return }
    down.post(tap: .cgSessionEventTap)
    up.post(tap: .cgSessionEventTap)
}

func printUsage() {
    let text = """
    mouseclicker — triple-click the same spot every 60 seconds (defaults).

    Usage:
      swift run mouseclicker --x <pixels> --y <pixels>
      .build/release/mouseclicker --x 400 --y 200

    Options:
      --x, -x          Horizontal distance from the left edge of the main screen (pixels)
      --y, -y          Vertical distance from the TOP edge of the main screen (pixels)
      --interval, -i   Seconds between each burst of clicks (default: 60)
      --clicks, -c     Clicks per burst (default: 3)
      --gap, -g        Seconds between clicks inside a burst (default: 0.05)
      --capture        Wait 5 seconds, then use the current cursor position (ignore --x/--y)
      --raw-quartz-y   Skip Y mirror for CGEvent (use if clicks land on the wrong vertical edge)
      -h, --help       This help

    First run: grant Accessibility access for Terminal (or your IDE) in
    System Settings → Privacy & Security → Accessibility, then run again.

    Stop: Control+C
    """
    print(text)
}

func parseArgs(_ args: [String]) -> (
    x: CGFloat?,
    y: CGFloat?,
    interval: TimeInterval,
    clicks: Int,
    gap: TimeInterval,
    capture: Bool,
    mirrorYForCGEvent: Bool,
    help: Bool
)? {
    var x: CGFloat?
    var y: CGFloat?
    var interval: TimeInterval = 60
    var clicks = 3
    var gap: TimeInterval = 0.05
    var capture = false
    var mirrorYForCGEvent = true
    var help = false

    var i = args.makeIterator()
    while let arg = i.next() {
        switch arg {
        case "-h", "--help":
            help = true
        case "--raw-quartz-y":
            mirrorYForCGEvent = false
        case "--capture":
            capture = true
        case "--x", "-x":
            guard let v = i.next(), let n = Double(v) else { return nil }
            x = CGFloat(n)
        case "--y", "-y":
            guard let v = i.next(), let n = Double(v) else { return nil }
            y = CGFloat(n)
        case "--interval", "-i":
            guard let v = i.next(), let n = Double(v) else { return nil }
            interval = n
        case "--clicks", "-c":
            guard let v = i.next(), let n = Int(v), n > 0 else { return nil }
            clicks = n
        case "--gap", "-g":
            guard let v = i.next(), let n = Double(v) else { return nil }
            gap = n
        default:
            if arg.hasPrefix("-") {
                fputs("Unknown option: \(arg)\n", stderr)
                return nil
            }
        }
    }

    return (x, y, interval, clicks, gap, capture, mirrorYForCGEvent, help)
}

@main
enum Main {
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        guard let parsed = parseArgs(args) else {
            printUsage()
            exit(1)
        }
        if parsed.help {
            printUsage()
            exit(0)
        }

        let point: CGPoint
        if parsed.capture {
            print("Move the cursor to the target. Starting in 5 seconds…")
            Thread.sleep(forTimeInterval: 5)
            let loc = NSEvent.mouseLocation
            guard let screen = screenContainingMouse(loc) ?? NSScreen.main else {
                fputs("Could not get a screen.\n", stderr)
                exit(1)
            }
            let frame = screen.frame
            let xFromLeft = loc.x - frame.minX
            let yFromTop = frame.maxY - loc.y
            let quartz = loc
            point = cgEventMouseCursorPosition(
                globalQuartz: quartz,
                mirrorYWithinScreen: parsed.mirrorYForCGEvent
            )
            let label = screen.localizedName
            let cgNote = parsed.mirrorYForCGEvent
                ? "CGEvent Y mirrored within this display (default; --raw-quartz-y to disable)."
                : "CGEvent uses raw Quartz Y (--raw-quartz-y)."
            print(
                "Quartz (bottom-left global): (\(Int(quartz.x)), \(Int(quartz.y))); on “\(label)” ≈ x=\(Int(xFromLeft)), y=\(Int(yFromTop)) from top-left (points). \(cgNote) Press Control+C to stop."
            )
        } else {
            guard let x = parsed.x, let y = parsed.y else {
                fputs("Provide --x and --y, or use --capture.\n\n", stderr)
                printUsage()
                exit(1)
            }
            let quartz = quartzPointFromTopLeft(x: x, yFromTop: y)
            point = cgEventMouseCursorPosition(
                globalQuartz: quartz,
                mirrorYWithinScreen: parsed.mirrorYForCGEvent
            )
            print(
                "Clicking \(parsed.clicks) time(s) every \(parsed.interval) s at (\(Int(x)), \(Int(y))) from top-left of main display. Press Control+C to stop."
            )
        }

        if parsed.interval <= 0 {
            fputs("Interval must be > 0.\n", stderr)
            exit(1)
        }

        signal(SIGINT) { _ in
            print("\nStopped.")
            exit(0)
        }

        while true {
            for _ in 0..<parsed.clicks {
                performClick(at: point)
                if parsed.gap > 0 {
                    Thread.sleep(forTimeInterval: parsed.gap)
                }
            }
            Thread.sleep(forTimeInterval: parsed.interval)
        }
    }
}
