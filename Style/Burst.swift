import AppKit

/// A top bar scene: it plays for a few seconds, then rests, so it costs next to nothing most of the time.
/// It may have several acts, played in turn. Every track must start and end in the resting position.
final class Burst {
    struct Track { let layer: CALayer, key: String, value: (Double) -> Any }

    let layer = CALayer()
    let seconds: Double
    let acts: [[Track]]
    private let every: Int
    private var ticks = 0

    /// `every` is the time from one start to the next, in seconds. `still` holds the parts that never move.
    init(size: CGSize, seconds: Double, every: Double, still: [CALayer] = [], acts: [[Track]]) {
        self.seconds = seconds
        self.every = Int(every * 10)
        self.acts = acts
        layer.bounds.size = size
        layer.masksToBounds = true
        for l in still + acts.joined().map(\.layer) where l.superlayer == nil { layer.addSublayer(l) }
        show(0)
    }

    func tick() {
        ticks += 1
        if ticks % every == 20 { play() } // two seconds after the start, then on schedule
    }

    private func play() {
        for track in acts[ticks / every % acts.count] {
            let a = CAKeyframeAnimation(keyPath: track.key), frames = Int(seconds * 30)
            a.values = (0...frames).map { track.value(Double($0) / 30) }
            a.duration = seconds
            a.preferredFrameRateRange = CAFrameRateRange(minimum: 24, maximum: 30, preferred: 30)
            track.layer.add(a, forKey: track.key) // gone when it ends: keeping it would cost about 10 MB
        }
    }

    func stop() { acts.joined().forEach { $0.layer.removeAllAnimations() } }

    /// Sets a still frame.
    func show(_ t: Double, act: Int = 0) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for track in acts[act] { track.layer.setValue(track.value(t), forKeyPath: track.key) }
        CATransaction.commit()
    }
}
