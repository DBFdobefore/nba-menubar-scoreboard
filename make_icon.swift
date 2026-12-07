import AppKit
import CoreGraphics

// 「海神之球 / Trident Ball」— NBA 菜单栏比分 App 图标
// 深蓝海洋渐变 + 橙色篮球 + 海神三叉戟，矢量绘制 1024x1024，再生成 .icns

let S = 1024
let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil, width: S, height: S, bitsPerComponent: 8, bytesPerRow: 0,
    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("context") }

func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [r/255, g/255, b/255, a])!
}

// 原点移到中心，y 向上
ctx.translateBy(x: CGFloat(S)/2, y: CGFloat(S)/2)

// MARK: - 背景圆角方形（macOS 图标轮廓）
ctx.saveGState()
let half: CGFloat = 436
let bgPath = CGPath(
    roundedRect: CGRect(x: -half, y: -half, width: half*2, height: half*2),
    cornerWidth: 196, cornerHeight: 196, transform: nil
)
ctx.addPath(bgPath)
ctx.clip()

let bgColors = [rgba(10, 28, 56), rgba(10, 74, 122), rgba(6, 180, 212)] as CFArray
let bgGrad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0, 0.58, 1])!
ctx.drawLinearGradient(
    bgGrad,
    start: CGPoint(x: -380, y: 400),
    end: CGPoint(x: 380, y: -400),
    options: []
)

// 中心青色光晕
let glowColors = [rgba(120, 236, 255, 0.55), rgba(6, 180, 212, 0.0)] as CFArray
let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0, 1])!
ctx.drawRadialGradient(
    glow, startCenter: CGPoint(x: -40, y: 120), startRadius: 10,
    endCenter: CGPoint(x: 0, y: 40), endRadius: 500, options: []
)

// 底部海浪纹理
ctx.setLineWidth(9)
for i in 0..<4 {
    let baseY: CGFloat = -330 - CGFloat(i) * 46
    let wave = CGMutablePath()
    wave.move(to: CGPoint(x: -460, y: baseY))
    wave.addCurve(
        to: CGPoint(x: 0, y: baseY + 26),
        control1: CGPoint(x: -280, y: baseY + 62),
        control2: CGPoint(x: -120, y: baseY - 32)
    )
    wave.addCurve(
        to: CGPoint(x: 460, y: baseY),
        control1: CGPoint(x: 140, y: baseY + 84),
        control2: CGPoint(x: 300, y: baseY - 26)
    )
    ctx.setStrokeColor(rgba(180, 245, 255, 0.16 + CGFloat(3-i)*0.04))
    ctx.addPath(wave)
    ctx.strokePath()
}
ctx.restoreGState()

// MARK: - 三叉戟（篮球后方，金色）
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: rgba(0, 0, 0, 0.35))

let goldColors = [rgba(255, 226, 150), rgba(255, 186, 73), rgba(214, 128, 30)] as CFArray
let goldGrad = CGGradient(colorsSpace: cs, colors: goldColors, locations: [0, 0.5, 1])!
func fillGold(_ path: CGPath) {
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    let b = path.boundingBoxOfPath
    ctx.drawLinearGradient(
        goldGrad,
        start: CGPoint(x: b.minX, y: b.maxY),
        end: CGPoint(x: b.maxX, y: b.minY),
        options: []
    )
    ctx.restoreGState()
}

// 中央长杆
let shaft = CGMutablePath()
shaft.move(to: CGPoint(x: -26, y: -400))
shaft.addLine(to: CGPoint(x: 26, y: -400))
shaft.addLine(to: CGPoint(x: 26, y: 150))
shaft.addLine(to: CGPoint(x: -26, y: 150))
shaft.closeSubpath()
fillGold(shaft)

// 中央矛尖
let tip = CGMutablePath()
tip.move(to: CGPoint(x: -60, y: 140))
tip.addLine(to: CGPoint(x: 60, y: 140))
tip.addLine(to: CGPoint(x: 0, y: 330))
tip.closeSubpath()
fillGold(tip)

// 左右叉臂（贝塞尔曲线）
for sign in [-1, 1] as [CGFloat] {
    let arm = CGMutablePath()
    arm.move(to: CGPoint(x: 20*sign, y: -70))
    arm.addCurve(to: CGPoint(x: 250*sign, y: 170),
                 control1: CGPoint(x: 150*sign, y: -40),
                 control2: CGPoint(x: 250*sign, y: 40))
    arm.addLine(to: CGPoint(x: 300*sign, y: 250))   // 叉尖外缘
    arm.addLine(to: CGPoint(x: 190*sign, y: 205))   // 叉尖内缘
    arm.addCurve(to: CGPoint(x: -12*sign, y: -20),
                 control1: CGPoint(x: 170*sign, y: 100),
                 control2: CGPoint(x: 60*sign, y: 30))
    arm.closeSubpath()
    fillGold(arm)

    let spear = CGMutablePath()
    spear.move(to: CGPoint(x: 190*sign, y: 190))
    spear.addLine(to: CGPoint(x: 305*sign, y: 250))
    spear.addLine(to: CGPoint(x: 235*sign, y: 320))
    spear.closeSubpath()
    fillGold(spear)
}

// 横档
let bar = CGMutablePath()
bar.move(to: CGPoint(x: -120, y: -90))
bar.addLine(to: CGPoint(x: 120, y: -90))
bar.addLine(to: CGPoint(x: 120, y: -40))
bar.addLine(to: CGPoint(x: -120, y: -40))
bar.closeSubpath()
fillGold(bar)

ctx.restoreGState()

// MARK: - 橙色篮球（前景）
let cy: CGFloat = -60
let r: CGFloat = 232

// 球体高光阴影
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 30, color: rgba(0, 0, 0, 0.40))
ctx.setFillColor(rgba(255, 120, 40))
ctx.fillEllipse(in: CGRect(x: -r, y: cy-r, width: r*2, height: r*2))
ctx.restoreGState()

// 球体径向渐变
ctx.saveGState()
ctx.addPath(CGPath(ellipseIn: CGRect(x: -r, y: cy-r, width: r*2, height: r*2), transform: nil))
ctx.clip()
let ballColors = [rgba(255, 190, 105), rgba(255, 130, 48), rgba(205, 74, 16)] as CFArray
let ballGrad = CGGradient(colorsSpace: cs, colors: ballColors, locations: [0, 0.5, 1])!
ctx.drawLinearGradient(
    ballGrad,
    start: CGPoint(x: -40, y: cy + r),
    end: CGPoint(x: 40, y: cy - r),
    options: []
)

// 缝线
ctx.setStrokeColor(rgba(74, 30, 8, 0.92))
ctx.setLineWidth(8)
ctx.setLineCap(.round)

// 竖线
ctx.move(to: CGPoint(x: 0, y: cy-r))
ctx.addLine(to: CGPoint(x: 0, y: cy+r))
ctx.strokePath()

// 横线
ctx.move(to: CGPoint(x: -r, y: cy))
ctx.addLine(to: CGPoint(x: r, y: cy))
ctx.strokePath()

// 左右弧线
for sign in [-1, 1] as [CGFloat] {
    let arc = CGMutablePath()
    arc.move(to: CGPoint(x: 0, y: cy-r))
    arc.addCurve(to: CGPoint(x: 0, y: cy+r),
                 control1: CGPoint(x: 210*sign, y: cy-r*0.45),
                 control2: CGPoint(x: 210*sign, y: cy+r*0.45))
    ctx.addPath(arc)
    ctx.strokePath()
}
ctx.restoreGState()

// 外圈描边
ctx.setStrokeColor(rgba(255, 214, 150, 0.55))
ctx.setLineWidth(5)
ctx.addPath(CGPath(ellipseIn: CGRect(x: -r, y: cy-r, width: r*2, height: r*2), transform: nil))
ctx.strokePath()

// MARK: - 导出 PNG
guard let cgImage = ctx.makeImage() else { fatalError("image") }
let nsImage = NSImage(cgImage: cgImage, size: NSSize(width: S, height: S))
guard let tiff = nsImage.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else { fatalError("png") }

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/tmp/icon_src.png"
try png.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
