import AppKit

/// Draws the snow with small layers. A tick slides three groups of flakes and touches about ten single layers.
final class SnowLayer: Moving {
    let layer = CALayer()
    private var snow: Snow
    private let small: CGImage, big: CGImage
    private var flakeLayers: [CALayer] = [], driftLayers: [[CALayer]] = [], columns: [CALayer] = []
    private let groups = (0..<Snow.groupCount).map { _ in CALayer() }
    let ground: CGFloat

    init(_ stage: Stage) {
        let scale = stage.scale
        snow = Snow(cols: stage.cols, rows: stage.rows, floor: Int((stage.dock / cell).rounded(.up)))
        small = stage.dots.small
        big = stage.dots.big
        ground = CGFloat(snow.target[stage.stand]) * cell
        layer.anchorPoint = .zero
        func add(_ l: CALayer) {
            l.anchorPoint = .zero
            l.contentsScale = scale
            layer.addSublayer(l)
        }
        let firs = Firs(stage, on: snow.target), forest = CALayer()
        add(forest)
        forest.contents = firs.picture(stage)
        forest.bounds.size = CGSize(width: CGFloat(stage.cols) * cell, height: CGFloat(firs.top) * cell)
        let tall = snow.target.max()! + 1
        let plain = image(cell, CGFloat(tall) * cell, scale) { g in // a whole column: small dots under a big one, because the top one is always big
            for r in 0..<tall { g.dot(cell / 2, (CGFloat(r) + 0.5) * cell, r == tall - 1 ? bigDot : smallDot, stage.dots.ink) }
        }
        for c in 0..<snow.cols {
            let column = CALayer() // its own group, so macOS skips the columns nothing landed on
            add(column)
            column.position.x = CGFloat(c) * cell
            column.contents = plain
            columns.append(column)
            driftLayers.append((0...snow.target[c]).map { r in // one spare on top for freshly landed snow
                let l = CALayer()
                l.frame = CGRect(x: 0, y: CGFloat(r) * cell, width: cell, height: cell)
                column.addSublayer(l)
                return l
            })
            drawColumn(c)
        }
        groups.forEach(add)
        for i in snow.flakes.indices {
            let l = CALayer()
            l.bounds.size = CGSize(width: cell, height: cell)
            l.anchorPoint = .zero
            groups[Snow.group(i)].addSublayer(l)
            flakeLayers.append(l)
            placeFlake(i)
        }
    }

    func tick() {
        let change = snow.step()
        for g in change.dropped {
            groups[g].position.y -= cell
            if groups[g].position.y < -100_000 { // start over before the numbers get too large to place dots exactly
                groups[g].position.y = 0
                snow.flakes.indices.filter { Snow.group($0) == g }.forEach(placeFlake)
            }
        }
        change.jumped.forEach(placeFlake)
        change.piled.forEach(drawColumn)
    }

    /// Swaps between two shared pictures, so nothing is redrawn or copied to the graphics chip.
    private func show(_ picture: CGImage?, on l: CALayer) {
        if (l.contents as AnyObject?) !== picture { l.contents = picture }
    }

    private func placeFlake(_ i: Int) {
        let f = snow.flakes[i]
        show(f.big ? big : small, on: flakeLayers[i])
        flakeLayers[i].position = CGPoint(x: CGFloat(f.col) * cell, y: CGFloat(f.row) * cell - groups[Snow.group(i)].position.y)
    }

    private func drawColumn(_ c: Int) {
        let cells = snow.drift[c]
        let column = columns[c], tall = snow.target.max()! + 1 // the picture is as tall as the tallest one, and a column shows its upper part
        column.bounds.size = CGSize(width: cell, height: CGFloat(cells.count) * cell)
        column.contentsRect = CGRect(x: 0, y: 1 - CGFloat(cells.count) / CGFloat(tall), width: 1, height: CGFloat(cells.count) / CGFloat(tall))
        for (r, l) in driftLayers[c].enumerated() { show(r < cells.count - 1 && cells[r] ? big : nil, on: l) }
    }

    /// True when every dot on screen is where the simulation says it is.
    var inStep: Bool {
        snow.flakes.indices.allSatisfy {
            let g = groups[Snow.group($0)].position, l = flakeLayers[$0].position, f = snow.flakes[$0]
            return (flakeLayers[$0].contents as AnyObject?) === (f.big ? big : small) && abs(g.x + l.x - CGFloat(f.col) * cell) < 0.01 && abs(g.y + l.y - CGFloat(f.row) * cell) < 0.01
        } && driftLayers.indices.allSatisfy { c in
            let cells = snow.drift[c]
            return abs(columns[c].bounds.height - CGFloat(cells.count) * cell) < 0.01 && driftLayers[c].enumerated().allSatisfy { r, l in
                return (l.contents as AnyObject?) === (r < cells.count - 1 && cells[r] ? big : nil)
            }
        }
    }
}
