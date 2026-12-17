#if DEBUG

import Foundation

/// A fake heart rate source for the simulator.
///
/// It simulates a workout instead of teleporting between zones:
///   - starts at a resting rate,
///   - climbs one step every `samplesPerStep` samples,
///   - turns around at the top and recovers back down,
///   - each sample eases toward the step's target instead of jumping to it,
///   - a small random error keeps the number from looking artificial.
///
/// The important part: heart rate now only changes zones when the simulated
/// workout actually moves a step, so the UI stops flipping on its own.
///
/// Python equivalent:
///     def heart_rate_stream():
///         level, direction, samples_at_level, current = 0, 1, 0, LEVELS[0]
///         while True:
///             ...
///             yield current + random.uniform(-5, 5)
struct MockHeartRateService: HeartRateProviding {
    /// Resting -> maximum, in BPM. One step per heart rate zone.
    /// With `maxHeartRate` 190 the boundaries are 114 / 133 / 152 / 171, so each
    /// level sits at the middle of its zone and the noise below can't cross over.
    private let levels: [Double] = [100, 120, 140, 160, 180]

    /// How many samples to stay at one level before moving to the next.
    /// With the default one-second interval, 45 samples is 45 seconds, so a
    /// full climb takes ~3 minutes and zone changes stay rare.
    private let samplesPerStep: Int

    /// Visible jitter, so the number is not perfectly flat.
    private let error = -5.0...5.0

    /// Time between two emitted samples.
    ///
    /// Always one second in the app. Tests pass a much shorter interval so
    /// they can read a couple hundred samples in a few hundred milliseconds.
    private let sampleInterval: Duration

    init(
        samplesPerStep: Int = 45,
        sampleInterval: Duration = .seconds(1)
    ) {
        self.samplesPerStep = samplesPerStep
        self.sampleInterval = sampleInterval
    }

    func requestAuthorization() async -> Bool {
        // Nothing to authorize: this is what lets it run in the simulator.
        true
    }

    func heartRateStream() -> AsyncStream<Double> {
        AsyncStream { continuation in
            let task = Task {
                var levelIndex = 0
                var direction = 1          // +1 = climbing, -1 = recovering
                var samplesAtLevel = 0
                var current = levels[0]

                while !Task.isCancelled {
                    // Advance one step and bounce between the lowest and highest level.
                    // Picking a random level instead used to jump 100 -> 180, a four-zone
                    // change in one sample, which no real workout produces.
                    if samplesAtLevel >= samplesPerStep {
                        samplesAtLevel = 0
                        if levelIndex == levels.count - 1 { direction = -1 }
                        if levelIndex == 0 { direction = 1 }
                        levelIndex += direction
                    }

                    // Ease toward the target so a step reads as effort, not a step function.
                    // `* 0.2` closes ~90% of the gap in about 10 samples.
                    current += (levels[levelIndex] - current) * 0.2
                    continuation.yield(current + Double.random(in: error))

                    samplesAtLevel += 1
                    try? await Task.sleep(for: sampleInterval)
                }
            }

            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

#endif
