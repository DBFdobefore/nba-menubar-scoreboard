import AppKit
import CoreText

/// 把球队队标和比分直接绘制成一张 NSImage。
/// MenuBarExtra 的 label 会被系统压成单张状态栏图片，多个 SwiftUI Image 子视图可能只渲染第一个，
/// 所以这里用 AppKit 一次性画完整张，确保两侧队标都出现。
enum TeamLogo {
    private static let scale: CGFloat = 2
    private static let logoSize: CGFloat = 16
    private static let barHeight: CGFloat = 22
    private static let gap: CGFloat = 4
    private static let scoreFont = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
    private static let suffixFont = NSFont.systemFont(ofSize: 10, weight: .regular)

    private static var imageCache: [String: NSImage] = [:]
    private static var logoCache: [String: NSImage] = [:]

    static func menuBarImage(away: String, home: String, score: String, suffix: String) -> NSImage? {
        guard let awayLogo = logo(for: away), let homeLogo = logo(for: home) else { return nil }

        let key = "\(away)|\(home)|\(score)|\(suffix)"
        if let cached = imageCache[key] { return cached }

        let scoreWidth = NSString(string: score).size(withAttributes: [.font: scoreFont]).width
        // suffix 用带前导空格的形式（如 " 1/2"），实际字形宽度以 Core Text 排版为准。
        let suffixWidth = suffix.isEmpty ? 0 : NSString(string: suffix).size(withAttributes: [.font: suffixFont]).width

        // 用游标累加各元素真实占位，宽度 = 最后一个元素画到的位置，末尾不留空白。
        var cursor: CGFloat = 0
        let logoY = (barHeight - logoSize) / 2
        let awayX = cursor
        cursor += logoSize + gap
        let scoreX = cursor
        cursor += scoreWidth + gap
        let homeX = cursor
        cursor += logoSize
        let suffixX = cursor + gap
        let totalWidth = suffix.isEmpty ? cursor : suffixX + suffixWidth

        let image = NSImage(size: NSSize(width: totalWidth * scale, height: barHeight * scale))
        image.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        let transform = NSAffineTransform()
        transform.scale(by: scale)
        transform.concat()

        awayLogo.draw(in: NSRect(x: awayX, y: logoY, width: logoSize, height: logoSize))
        drawCentered(score, font: scoreFont, color: .labelColor, x: scoreX, width: scoreWidth)
        homeLogo.draw(in: NSRect(x: homeX, y: logoY, width: logoSize, height: logoSize))

        if !suffix.isEmpty {
            // 序号用简单绘制，避免 Core Text 在小字号 + 大 x 偏移下绘制丢失。
            let attributes: [NSAttributedString.Key: Any] = [
                .font: suffixFont,
                .foregroundColor: NSColor.labelColor
            ]
            let textHeight = suffixFont.ascender - suffixFont.descender
            let y = (barHeight - textHeight) / 2 - suffixFont.descender
            NSString(string: suffix).draw(at: NSPoint(x: suffixX, y: y), withAttributes: attributes)
        }

        image.unlockFocus()
        image.size = NSSize(width: totalWidth, height: barHeight)
        image.isTemplate = false
        if imageCache.count > 200 { imageCache.removeAll() }
        imageCache[key] = image
        return image
    }

    private static func drawCentered(_ text: String, font: NSFont, color: NSColor, x: CGFloat, width: CGFloat) {
        // 用 Core Text 的真实字形边界计算，避免 ascender/descender 估算导致文字整体上飘。
        let attr = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let line = CTLineCreateWithAttributedString(attr)
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var leading: CGFloat = 0
        CTLineGetTypographicBounds(line, &ascent, &descent, &leading)

        // lockFocus 的坐标系原点在左下角，y 向上。让字形的视觉中线落在 barHeight/2。
        // Core Text 的 descent 是正数（baseline 之下的距离），不要重复加。
        let glyphCenter = (ascent - descent) / 2
        let baseline = barHeight / 2 - glyphCenter
        NSGraphicsContext.current?.cgContext.saveGState()
        NSGraphicsContext.current?.cgContext.translateBy(x: x, y: baseline)
        CTLineDraw(line, NSGraphicsContext.current!.cgContext)
        NSGraphicsContext.current?.cgContext.restoreGState()
    }

    /// SwiftUI 视图里复用同一套本地队标资源。
    static func image(for abbreviation: String) -> NSImage? {
        logo(for: abbreviation)
    }

    private static func logo(for abbreviation: String) -> NSImage? {
        let canonical = TeamMapper.canonical(abbreviation)
        if let cached = logoCache[canonical] { return cached }

        // canonical 已把 ESPN 变体（UTAH/NY/NO/WAS...）归一到本地文件名。
        // 再加一层前缀兜底：万一将来出现新缩写（如 UTAH 直接传进来），也能命中 UTA.png。
        var candidates = [canonical]
        if canonical.count == 3 {
            candidates.append(canonical)
        }
        let all = (Bundle.main.urls(forResourcesWithExtension: "png", subdirectory: "Logos") ?? [])
            .compactMap { $0.deletingPathExtension().lastPathComponent }
        if let match = all.first(where: { canonical.hasPrefix($0) || $0.hasPrefix(canonical) }) {
            candidates.append(match)
        }

        guard let url = candidates.compactMap({
            Bundle.main.url(forResource: $0, withExtension: "png", subdirectory: "Logos")
        }).first, let image = NSImage(contentsOf: url) else { return nil }

        logoCache[canonical] = image
        return image
    }
}
