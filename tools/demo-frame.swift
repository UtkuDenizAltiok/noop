// An animation, an empty body or a visible status bar alone cannot establish that the screen is ready.
// A second optional capture checks stability. A person still needs to inspect the result.
import AppKit

func readFrame(_ path: String) -> NSBitmapImageRep {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let image = NSBitmapImageRep(data: data), image.pixelsWide >= 40, image.pixelsHigh >= 40
    else { exit(2) }
    return image
}

let arguments = CommandLine.arguments
guard (2...3).contains(arguments.count) else { exit(2) }
let image = readFrame(arguments[1])
let earlier = arguments.count == 3 ? readFrame(arguments[2]) : nil
if let earlier, earlier.pixelsWide != image.pixelsWide || earlier.pixelsHigh != image.pixelsHigh { exit(2) }

var lightest: CGFloat = 0
var darkest: CGFloat = 1
var changed = 0, sampled = 0
for y in stride(from: image.pixelsHigh / 6, to: image.pixelsHigh * 5 / 6, by: 6) {
    for x in stride(from: image.pixelsWide / 10, to: image.pixelsWide * 9 / 10, by: 6) {
        guard let c = image.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB) else { exit(2) }
        let v = (c.redComponent + c.greenComponent + c.blueComponent) / 3
        lightest = max(lightest, v)
        darkest = min(darkest, v)
        if let earlier {
            guard let p = earlier.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB) else { exit(2) }
            sampled += 1
            if max(abs(p.redComponent - c.redComponent), abs(p.greenComponent - c.greenComponent),
                   abs(p.blueComponent - c.blueComponent)) > 0.1 { changed += 1 }
        }
    }
}
// Allow tiny rendering differences while rejecting a rolling number or a screen fading in.
exit(lightest - darkest > 0.1 && changed * 1000 <= sampled ? 0 : 1)
