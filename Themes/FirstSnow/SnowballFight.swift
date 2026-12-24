import AppKit

/// Two stick figures and a snowball: one gets hit, throws back, and misses. The next time the other one wins.
func snowballFight(_ size: CGSize, _ scale: CGFloat) -> Burst {
    let snow = rgb(245, 245, 240)
    let bodies = [pen(chalk, scale), pen(chalk, scale)]
    let scarves = [pen(accent, scale, width: 2), pen(rgb(122, 162, 196), scale, width: 2)]
    let spots: [CGFloat] = [size.width * 0.2, size.width * 0.8]

    func disc(_ r: CGFloat) -> CALayer {
        let l = CALayer()
        l.bounds.size = CGSize(width: 2 * r, height: 2 * r)
        l.cornerRadius = r
        l.backgroundColor = snow
        l.contentsScale = scale
        return l
    }
    let balls = [disc(2), disc(2)]
    // Eight crumbs for each of the two splashes.
    let crumbs = (0..<16).map { disc($0 % 3 == 0 ? 1.1 : 0.7) }
    // A small heap of spare snowballs next to each fighter.
    let heaps = spots.enumerated().flatMap { i, x in
        [(-3.8, 0), (0, 0), (-1.9, 3)].map { dx, dy in
            let d = disc(1.8), out: CGFloat = i == 0 ? -1 : 1
            d.position = CGPoint(x: x + out * (11 - dx), y: 3 + dy)
            return d
        }
    }

    func act(winner: Int) -> [Burst.Track] {
        let loser = 1 - winner
        let toLoser: CGFloat = winner == 0 ? 1 : -1

        /// Scoop at `t0`, wind up, let go at `t0 + 1.4`, and come to rest. The arm makes one full turn.
        func throwing(_ f: inout Figure, _ t: Double, _ t0: Double) {
            f.crouch += bump(t, t0, t0 + 0.8)
            let back = ramp(t, t0 + 0.7, t0 + 1.15), swing = ramp(t, t0 + 1.2, t0 + 1.5), rest = ramp(t, t0 + 1.7, t0 + 2.3)
            f.arm += bump(t, t0, t0 + 0.8) * 0.3 - 2.7 * back - 2.3 * swing - (2 * .pi - 5) * rest
            f.otherArm += 1.6 * bump(t, t0 + 0.7, t0 + 1.6)
            f.lean += -0.25 * bump(t, t0 + 0.7, t0 + 1.4) + 0.45 * bump(t, t0 + 1.25, t0 + 2)
        }
        func hero(_ t: Double) -> Figure {
            var f = Figure(x: spots[winner], facing: toLoser)
            throwing(&f, t, 0.2)
            f.crouch += 1.15 * bump(t, 4.35, 5.35)          // ducks
            let hop = bump(t, 5.6, 6) + bump(t, 6, 6.4) // cheers
            let cheer = ramp(t, 5.4, 5.6) - ramp(t, 6.4, 6.8)
            f.jump = 3 * hop
            f.arm += 2.4 * cheer
            f.otherArm -= 2.3 * cheer
            return f
        }
        func rival(_ t: Double) -> Figure {
            var f = Figure(x: spots[loser], facing: -toLoser)
            let hit = bump(t, 2.15, 2.95)
            f.lean = -0.55 * hit
            f.jump = 1.5 * bump(t, 2.15, 2.45)
            f.arm += 1.6 * hit
            f.otherArm -= 1.3 * hit
            throwing(&f, t, 2.95)
            f.crouch += 0.35 * (ramp(t, 5.4, 5.8) - ramp(t, 6.5, 7)) // sulks
            f.lean += 0.4 * (ramp(t, 5.4, 5.8) - ramp(t, 6.5, 7))
            return f
        }
        let people = winner == 0 ? [hero, rival] : [rival, hero]

        /// In the hand from the scoop to the throw, then along an arc.
        func flight(_ who: @escaping (Double) -> Figure, _ t0: Double, _ time: Double, _ end: CGPoint, _ high: CGFloat) -> (Double) -> Any {
            let go = t0 + 1.42, from = who(go).hand
            return { t in
                guard t > go else { return NSValue(point: who(max(t, t0 + 0.4)).hand) }
                let k = CGFloat(min(1, (t - go) / time))
                return NSValue(point: CGPoint(x: from.x + (end.x - from.x) * k, y: from.y + (end.y - from.y) * k + high * 4 * k * (1 - k)))
            }
        }
        func shown(_ a: Double, _ b: Double) -> (Double) -> Any { { $0 >= a && $0 < b ? Float(1) : Float(0) } }

        let face = rival(2.15).head
        let past = CGPoint(x: spots[winner] - toLoser * 26, y: 3)
        let splashes = [(2.17, CGPoint(x: face.x - toLoser * 3, y: face.y)), (4.97, past)]
        var tracks: [Burst.Track] = []
        for i in 0..<2 {
            tracks.append(.init(layer: bodies[i], key: "path") { people[i]($0).body })
            tracks.append(.init(layer: scarves[i], key: "path") { t in
                people[i](t).scarf(CGFloat(sin(t * 7 + Double(i)) * (ramp(t, 0, 0.6) - ramp(t, 6.4, 7))))
            })
        }
        tracks.append(.init(layer: balls[0], key: "position", value: flight(hero, 0.2, 0.55, splashes[0].1, 5)))
        tracks.append(.init(layer: balls[0], key: "opacity", value: shown(0.6, 2.17)))
        tracks.append(.init(layer: balls[1], key: "position", value: flight(rival, 2.95, 0.6, past, 5.5)))
        tracks.append(.init(layer: balls[1], key: "opacity", value: shown(3.35, 4.97)))
        for (i, crumb) in crumbs.enumerated() {
            let (t0, at) = splashes[i / 8], n = Double(i % 8)
            let vx = (n - 3.5) * 7 - Double(toLoser) * (i < 8 ? 8 : -8), vy = 12 + (n * 5).truncatingRemainder(dividingBy: 8) * 5
            tracks.append(.init(layer: crumb, key: "position") { t in
                let k = min(0.7, max(0, t - t0))
                return NSValue(point: CGPoint(x: at.x + vx * k, y: max(1.5, at.y + vy * k - 75 * k * k)))
            })
            tracks.append(.init(layer: crumb, key: "opacity") { t in
                t < t0 ? Float(0) : Float(1 - ramp(t, t0 + 0.35, t0 + 0.75))
            })
        }
        return tracks
    }
    return Burst(size: size, seconds: 7, every: 30, still: heaps, acts: [act(winner: 0), act(winner: 1)])
}
