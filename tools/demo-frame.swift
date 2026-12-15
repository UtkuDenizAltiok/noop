// Reject an empty simulator launch frame even if the status bar is visible.
// This guard does not identify a screen. Inspect each image after capture.
import AppKit

guard CommandLine.arguments.count == 2,
      let data = try? Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1])),
      let image = NSBitmapImageRep(data: data), image.pixelsWide >= 40, image.pixelsHigh >= 40
else { exit(2) }

var lightest: CGFloat = 0
var darkest: CGFloat = 1
for y in stride(from: image.pixelsHigh / 6, to: image.pixelsHigh * 5 / 6, by: 6) {
    for x in stride(from: image.pixelsWide / 10, to: image.pixelsWide * 9 / 10, by: 6) {
        guard let c = image.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB) else { exit(2) }
        let v = (c.redComponent + c.greenComponent + c.blueComponent) / 3
        lightest = max(lightest, v)
        darkest = min(darkest, v)
        if lightest - darkest > 0.1 { exit(0) }
    }
}
exit(1)
