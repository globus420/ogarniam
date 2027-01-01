import SwiftUI

/// Kropek: wlasna postac z listkiem na glowie. Woda wypelnia go od dolu, a listek wiednie albo kwitnie.
struct PetView: View {
    let mood: PetMood
    let level: Double
    var skin = 0

    private struct Drop: Shape {
        func path(in r: CGRect) -> Path {
            let s = min(r.width, r.height) / 100
            let p = { (x: CGFloat, y: CGFloat) in CGPoint(x: r.midX + (x - 50) * s, y: r.midY + (y - 50) * s) }
            var path = Path()
            path.move(to: p(50, 20))
            path.addCurve(to: p(17, 63), control1: p(40, 30), control2: p(17, 44))
            path.addCurve(to: p(50, 95), control1: p(17, 82), control2: p(31, 95))
            path.addCurve(to: p(83, 63), control1: p(69, 95), control2: p(83, 82))
            path.addCurve(to: p(50, 20), control1: p(83, 44), control2: p(60, 30))
            path.closeSubpath()
            return path
        }
    }

    static func colors(_ skin: Int) -> (light: Color, deep: Color) {
        let list: [(Color, Color)] = [
            (Color(red: 0.76, green: 0.90, blue: 1.0), Color(red: 0.24, green: 0.60, blue: 0.97)),
            (Color(red: 0.88, green: 0.83, blue: 1.0), Color(red: 0.50, green: 0.36, blue: 0.95)),
            (Color(red: 0.78, green: 0.96, blue: 0.89), Color(red: 0.14, green: 0.70, blue: 0.56)),
            (Color(red: 1.0, green: 0.85, blue: 0.90), Color(red: 0.94, green: 0.39, blue: 0.57)),
            (Color(red: 0.98, green: 0.90, blue: 1.0), Color(red: 0.76, green: 0.49, blue: 0.95))
        ]
        return list[max(0, min(list.count - 1, skin))]
    }

    private static func mane(_ ctx: GraphicsContext, _ p: (CGFloat, CGFloat) -> CGPoint, _ s: CGFloat, _ mood: PetMood) {
        let dry = mood == .dry
        let strands: [(CGFloat, CGFloat, CGFloat, Color)] = [
            (35, 29, 8.5, Color(red: 1.0, green: 0.56, blue: 0.74)), (25, 39, 9, Color(red: 1.0, green: 0.78, blue: 0.48)),
            (18, 51, 9, Color(red: 0.55, green: 0.88, blue: 0.70)), (15, 64, 8.5, Color(red: 0.49, green: 0.78, blue: 1.0)),
            (17, 76, 7.5, Color(red: 0.76, green: 0.60, blue: 1.0))
        ]
        for (x, y, r, color) in strands {
            ctx.fill(Path(ellipseIn: CGRect(x: p(x, y).x - r * s, y: p(x, y).y - r * s, width: 2 * r * s, height: 2 * r * s)), with: .color(dry ? Color(white: 0.78) : color))
        }
        for side: CGFloat in [-1, 1] {
            var ear = Path()
            ear.move(to: p(50 + side * 11, 33))
            ear.addQuadCurve(to: p(50 + side * 20, 17), control: p(50 + side * 12, 21))
            ear.addQuadCurve(to: p(50 + side * 25, 42), control: p(50 + side * 27, 28))
            ear.closeSubpath()
            ctx.fill(ear, with: .color(dry ? Color(white: 0.85) : Color(red: 0.96, green: 0.80, blue: 0.98)))
        }
        var horn = Path()
        horn.move(to: p(43.5, 27))
        horn.addLine(to: p(50, 0))
        horn.addLine(to: p(56.5, 27))
        horn.addQuadCurve(to: p(43.5, 27), control: p(50, 31))
        ctx.fill(horn, with: .color(dry ? Color(red: 0.80, green: 0.74, blue: 0.60) : Color(red: 1.0, green: 0.80, blue: 0.33)))
        for y: CGFloat in [10, 17, 24] {
            let half = y * 0.24
            var line = Path()
            line.move(to: p(50 - half, y + 1.5))
            line.addQuadCurve(to: p(50 + half, y - 1.5), control: p(50, y + 2.5))
            ctx.stroke(line, with: .color(Color(red: 0.86, green: 0.60, blue: 0.16)), style: StrokeStyle(lineWidth: 1.5 * s, lineCap: .round))
        }
        if mood == .full {
            for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(68, 8, 5), (30, 9, 3.6), (82, 24, 3.4)] {
                var star = Path()
                star.move(to: p(x, y - r))
                star.addQuadCurve(to: p(x + r, y), control: p(x, y))
                star.addQuadCurve(to: p(x, y + r), control: p(x, y))
                star.addQuadCurve(to: p(x - r, y), control: p(x, y))
                star.addQuadCurve(to: p(x, y - r), control: p(x, y))
                ctx.fill(star, with: .color(Color(red: 1.0, green: 0.82, blue: 0.36)))
            }
        }
    }

    var body: some View {
        Canvas { ctx, size in
            let side = min(size.width, size.height)
            let s = side / 100
            let ox = (size.width - side) / 2, oy = (size.height - side) / 2
            let p = { (x: CGFloat, y: CGFloat) in CGPoint(x: ox + x * s, y: oy + y * s) }
            let frame = CGRect(x: ox, y: oy, width: side, height: side)
            let ink = Color(red: 0.10, green: 0.14, blue: 0.30)
            let tone = PetView.colors(skin)

            // jednorozec: grzywa, uszy i zloty rog zamiast listka
            let unicorn = skin == 4
            if unicorn { PetView.mane(ctx, p, s, mood) }

            // lodyga i listki
            let limp = mood == .dry || mood == .thirsty
            let green = mood == .dry ? Color(red: 0.71, green: 0.60, blue: 0.36) : Color(red: 0.33, green: 0.74, blue: 0.38)
            var stem = Path()
            stem.move(to: p(50, 23))
            stem.addQuadCurve(to: limp ? p(58, 13) : p(50, 8), control: limp ? p(50, 12) : p(48, 15))
            if !unicorn { ctx.stroke(stem, with: .color(green), style: StrokeStyle(lineWidth: 3 * s, lineCap: .round)) }
            let top = limp ? p(58, 13) : p(50, 9)
            for side in [-1.0, 1.0] where !unicorn {
                var leaf = Path()
                leaf.move(to: .zero)
                leaf.addQuadCurve(to: CGPoint(x: 17 * s, y: 0), control: CGPoint(x: 8 * s, y: -10 * s))
                leaf.addQuadCurve(to: .zero, control: CGPoint(x: 8 * s, y: 5 * s))
                let turn = limp ? (side > 0 ? 62.0 : 128.0) : (side > 0 ? -24.0 : 204.0)
                ctx.fill(leaf.applying(CGAffineTransform(translationX: top.x, y: top.y).rotated(by: turn * .pi / 180)), with: .color(green))
            }
            if mood == .full, !unicorn {
                for i in 0..<5 {
                    let a = Double(i) / 5 * 2 * .pi - .pi / 2
                    let c = CGPoint(x: top.x + CGFloat(cos(a)) * 5.2 * s, y: top.y - 1 * s + CGFloat(sin(a)) * 5.2 * s)
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - 4.2 * s, y: c.y - 4.2 * s, width: 8.4 * s, height: 8.4 * s)), with: .color(Color(red: 1.0, green: 0.62, blue: 0.76)))
                }
                ctx.fill(Path(ellipseIn: CGRect(x: top.x - 3.4 * s, y: top.y - 4.4 * s, width: 6.8 * s, height: 6.8 * s)), with: .color(Color(red: 1.0, green: 0.82, blue: 0.30)))
            }

            // cialo i woda
            let body = Drop().path(in: frame)
            ctx.fill(body, with: .color(mood == .dry ? Color(red: 0.90, green: 0.90, blue: 0.93) : tone.light))
            var inside = ctx
            inside.clip(to: body)
            let y = 95 - 70 * CGFloat(max(0.06, min(1, level)))
            var wave = Path()
            wave.move(to: p(10, y))
            wave.addCurve(to: p(90, y), control1: p(35, y - 5), control2: p(62, y + 5))
            wave.addLine(to: p(90, 100))
            wave.addLine(to: p(10, 100))
            wave.closeSubpath()
            inside.fill(wave, with: .linearGradient(Gradient(colors: [tone.deep.opacity(0.78), tone.deep]), startPoint: p(50, y), endPoint: p(50, 96)))
            inside.fill(Path(ellipseIn: CGRect(x: ox + 27 * s, y: oy + 42 * s, width: 10 * s, height: 16 * s)), with: .color(.white.opacity(0.55)))

            // twarz na jasnym polu, zeby byla czytelna przy kazdym poziomie wody
            ctx.fill(Path(ellipseIn: CGRect(x: ox + 29 * s, y: oy + 50 * s, width: 42 * s, height: 33 * s)), with: .color(.white.opacity(0.88)))
            let line = StrokeStyle(lineWidth: 2.9 * s, lineCap: .round)
            for x in [40.0, 60.0] {
                if mood == .asleep || mood == .full {
                    var eye = Path()
                    let up: CGFloat = mood == .full ? -5 : 4
                    eye.move(to: p(x - 4.5, 64))
                    eye.addQuadCurve(to: p(x + 4.5, 64), control: p(x, 64 + up))
                    ctx.stroke(eye, with: .color(ink), style: line)
                } else {
                    let h: CGFloat = mood == .dry ? 5.5 : 8.6
                    ctx.fill(Path(ellipseIn: CGRect(x: ox + (x - 3.4) * s, y: oy + (64 - h / 2) * s, width: 6.8 * s, height: h * s)), with: .color(ink))
                    ctx.fill(Path(ellipseIn: CGRect(x: ox + (x - 0.6) * s, y: oy + (64 - h / 2 + 1.2) * s, width: 2.5 * s, height: 2.5 * s)), with: .color(.white))
                }
                if mood == .happy || mood == .full || mood == .fine {
                    ctx.fill(Path(ellipseIn: CGRect(x: ox + (x + (x < 50 ? -9 : 3)) * s, y: oy + 70 * s, width: 6 * s, height: 3.8 * s)), with: .color(Color(red: 1.0, green: 0.55, blue: 0.62).opacity(0.7)))
                }
            }
            var mouth = Path()
            switch mood {
            case .happy, .full:
                mouth.move(to: p(43.5, 71))
                mouth.addQuadCurve(to: p(56.5, 71), control: p(50, 82))
                mouth.closeSubpath()
                ctx.fill(mouth, with: .color(ink))
            case .fine:
                mouth.move(to: p(45, 72))
                mouth.addQuadCurve(to: p(55, 72), control: p(50, 77))
                ctx.stroke(mouth, with: .color(ink), style: line)
            case .asleep:
                ctx.fill(Path(ellipseIn: CGRect(x: ox + 47.5 * s, y: oy + 71.5 * s, width: 5 * s, height: 5 * s)), with: .color(ink))
            case .thirsty, .dry:
                mouth.move(to: p(44.5, 76))
                mouth.addQuadCurve(to: p(55.5, 76), control: p(50, 70))
                ctx.stroke(mouth, with: .color(ink), style: line)
                if mood == .thirsty {
                    var sweat = Path()
                    sweat.move(to: p(74, 45))
                    sweat.addQuadCurve(to: p(74, 55), control: p(68, 53))
                    sweat.addQuadCurve(to: p(74, 45), control: p(80, 53))
                    ctx.fill(sweat, with: .color(tone.deep))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
