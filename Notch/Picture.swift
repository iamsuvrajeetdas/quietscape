import AppKit
import UniformTypeIdentifiers

/// Turns files and copies into what the board shows and hands out.
enum Picture {
    private static func source(_ c: Shelf.Content) -> CGImageSource? {
        switch c {
        case .text: nil
        case .image(let d): CGImageSourceCreateWithData(d as CFData, nil)
        case .file(let f): CGImageSourceCreateWithURL(f as CFURL, nil)
        }
    }

    /// Fills `Board.inner` at twice its size, for a sharp screen. What does not fit is cut off on both sides.
    static func small(_ c: Shelf.Content) -> CGImage? {
        let w = Int(Board.inner.width) * 2, h = Int(Board.inner.height) * 2
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceThumbnailMaxPixelSize: 480, kCGImageSourceShouldCache: false]
        guard let s = source(c), let i = CGImageSourceCreateThumbnailAtIndex(s, 0, options as CFDictionary),
              let g = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return nil }
        let k = max(CGFloat(w) / CGFloat(i.width), CGFloat(h) / CGFloat(i.height)), size = CGSize(width: CGFloat(i.width) * k, height: CGFloat(i.height) * k)
        g.interpolationQuality = .high
        g.draw(i, in: CGRect(x: (CGFloat(w) - size.width) / 2, y: (CGFloat(h) - size.height) / 2, width: size.width, height: size.height))
        return g.makeImage()
    }

    /// The first picture in a copied piece of a document.
    static func attached(_ rtfd: Data) -> Data? {
        guard let s = NSAttributedString(rtfd: rtfd, documentAttributes: nil) else { return nil }
        var found: Data?
        s.enumerateAttribute(.attachment, in: NSRange(location: 0, length: s.length)) { a, _, stop in
            guard let d = (a as? NSTextAttachment)?.fileWrapper?.regularFileContents, let s = CGImageSourceCreateWithData(d as CFData, nil),
                  let type = CGImageSourceGetType(s) as String?, UTType(type)?.conforms(to: .image) == true else { return } // a PDF opens too, but is none
            found = d
            stop.pointee = true
        }
        return found
    }

    /// Every app takes a PNG. macOS makes the other formats from it when an app asks for them.
    static func png(_ c: Shelf.Content) -> Data? {
        guard let s = source(c) else { return nil }
        let about = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any], turned = about?[kCGImagePropertyOrientation] as? Int ?? 1 != 1
        if !turned, CGImageSourceGetType(s) as String? == UTType.png.identifier {
            if case .file(let f) = c { return try? Data(contentsOf: f) }
            if case .image(let d) = c { return d }
        }
        let out = NSMutableData()
        guard let d = CGImageDestinationCreateWithData(out, UTType.png.identifier as CFString, 1, nil) else { return nil }
        if turned { // a phone photo lies on its side and carries a note to turn it. Many apps ignore that note in a PNG.
            let side = max(about?[kCGImagePropertyPixelWidth] as? Int ?? 0, about?[kCGImagePropertyPixelHeight] as? Int ?? 0)
            let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: side]
            guard let i = CGImageSourceCreateThumbnailAtIndex(s, 0, options as CFDictionary) else { return nil }
            CGImageDestinationAddImage(d, i, nil)
        } else { CGImageDestinationAddImageFromSource(d, s, 0, nil) }
        return CGImageDestinationFinalize(d) ? out as Data : nil
    }
}
