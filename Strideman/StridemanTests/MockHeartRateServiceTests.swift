import Testing
@testable import Strideman

@Suite("MockHeartRateService")
struct MockHeartRateServiceTests {
    /// Fast settings: 5 samples per level and 1 ms between samples, so a test
    /// can read 200 samples (and climb through several levels) in ~200 ms.
    private let service = MockHeartRateService(
        samplesPerStep: 5,
        sampleInterval: .milliseconds(1)
    )

    @Test func readingsStayWithinTheSimulatedRange() async {
        let readings = await collect(200)
        #expect(readings.count == 200)
        #expect(readings.allSatisfy { (95.0...185.0).contains($0) })
    }

    @Test func consecutiveReadingsNeverSkipAHeartRateZone() async {
        let readings = await collect(200)
        let zones = readings.map { HeartRateZone(bpm: $0) }

        for (previous, next) in zip(zones, zones.dropFirst()) {
            #expect(
                abs(next.rawValue - previous.rawValue) <= 1,
                "Zone jumped from \(previous) to \(next)"
            )
        }
    }

    @Test func theWorkoutChangesZones() async {
        let readings = await collect(200)
        let zones = Set(readings.map { HeartRateZone(bpm: $0) })
        #expect(zones.count > 1)
    }

    private func collect(_ count: Int) async -> [Double] {
        var readings: [Double] = []
        for await bpm in service.heartRateStream() {
            readings.append(bpm)
            if readings.count == count { break }
        }
        return readings
    }
}
