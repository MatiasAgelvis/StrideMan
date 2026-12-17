import Testing
@testable import Strideman

@Suite("HeartRateZone")
struct HeartRateZoneTests {
    // With the default 190 BPM maximum the boundaries are:
    //   60% -> 114, 70% -> 133, 80% -> 152, 90% -> 171
    // The ranges are half-open (`..<`), so a reading exactly on a boundary
    // belongs to the higher zone.
    @Test func belowSixtyPercentIsZoneOne() {
        #expect(HeartRateZone(bpm: 0) == .zone1)
        #expect(HeartRateZone(bpm: 113.9) == .zone1)
    }

    @Test func boundariesBelongToTheHigherZone() {
        #expect(HeartRateZone(bpm: 114) == .zone2)
        #expect(HeartRateZone(bpm: 133) == .zone3)
        #expect(HeartRateZone(bpm: 152) == .zone4)
        #expect(HeartRateZone(bpm: 171) == .zone5)
        #expect(HeartRateZone(bpm: 190) == .zone5)
    }

    @Test func readingsJustBelowBoundariesStayInTheLowerZone() {
        #expect(HeartRateZone(bpm: 113.99) == .zone1)
        #expect(HeartRateZone(bpm: 132.99) == .zone2)
        #expect(HeartRateZone(bpm: 151.99) == .zone3)
        #expect(HeartRateZone(bpm: 170.99) == .zone4)
    }

    @Test func badInputFallsBackToZoneOne() {
        #expect(HeartRateZone(bpm: .nan) == .zone1)
        #expect(HeartRateZone(bpm: .infinity) == .zone1)
        #expect(HeartRateZone(bpm: 150, maxHeartRate: 0) == .zone1)
        #expect(HeartRateZone(bpm: 150, maxHeartRate: -190) == .zone1)
    }

    @Test func maximumHeartRateChangesTheZone() {
        // 150 / 160 = 0.9375 -> zone 5
        #expect(HeartRateZone(bpm: 150, maxHeartRate: 160) == .zone5)
        // 150 / 200 = 0.75 -> zone 3
        #expect(HeartRateZone(bpm: 150, maxHeartRate: 200) == .zone3)
    }
}
