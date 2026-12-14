import Foundation
import HealthKit

final class HealthKitHeartRateService: HeartRateProviding {
    private let healthStore = HKHealthStore()
    // .heartRate is a defined constant in HKQuantityTypeIdentifier
    // quantityType(forIdentifier:) returns HKQuantityType? (optional).
    // The ! unwraps it to a non-optional HKQuantityType.
    // Safe because .heartRate always exists as a defined constant.
    private let heartRateType = HKQuantityType.quantityType(forIdentifier: HKQuantityTypeIdentifier.heartRate)!

    /// How far back the query looks for readings.
    ///
    /// Without a start date an anchored query returns the whole heart-rate history,
    /// so the "current" reading can be the newest sample even if it is days old
    /// (for example right after a fresh install).
    private let lookback: TimeInterval = 5 * 60

    func requestAuthorization() async -> Bool {
        // guard prevents execution if HealthKit is not available
        // similar to nesting the rest of the code in an if statement.
        // Static method of HKHealthStore to check if health data is available
        // on the device
        guard HKHealthStore.isHealthDataAvailable() else { return false }

        // Sets of authorization types to request
        let read: Set<HKObjectType> = [heartRateType]
        // empty set, we only read HR, never save health data
        let write: Set<HKSampleType> = []

        do{
            // if authorization succeeds, return true
            // instance method of HKHealthStore to request authorization
            // NOTE: A successful return here does NOT mean the user granted access.
            // HealthKit intentionally hides read permission status for privacy.
            // We'll only know for sure when queries return data (or don't).
            try await healthStore.requestAuthorization(toShare: write, read: read)

            return true
        }
        catch{
            return false
        }
    }

    func heartRateStream() -> AsyncStream<Double>{
        let hkCourt: HKUnit = HKUnit.count().unitDivided(by: .minute())

        func handleSamples(_ samples: [HKSample]?, _ continuation: AsyncStream<Double>.Continuation) {
        // Only samples from the last few minutes count as "current".
        // `.strictStartDate` requires the sample to start after this date.
        // `end: nil` leaves the upper bound open, so newly recorded samples
        // keep flowing in as long as the query lives.
        let predicate = HKQuery.predicateForSamples(
            withStart: Date().addingTimeInterval(-lookback),
            end: nil,
            options: .strictStartDate
        )

            guard let samples = samples as? [HKQuantitySample] else { return }
            guard let latest = samples.last else { return }

            let heartRate = latest.quantity.doubleValue(for: hkCourt)
            continuation.yield(heartRate)
        }

        return AsyncStream { continuation in
            let query = HKAnchoredObjectQuery(
                type: heartRateType,
                predicate: predicate,
                anchor: nil,
                limit: HKObjectQueryNoLimit,
                resultsHandler: { query, samples, deleted, anchor, error in
                    handleSamples(samples, continuation)
                }
            )


            // update handler keeps the stream alive
            query.updateHandler = { query, samples, deleted, anchor, error in
                handleSamples(samples, continuation)
            }

            continuation.onTermination = { @Sendable _ in
                self.healthStore.stop(query)
            }


            healthStore.execute(query)
        }
    }

}
