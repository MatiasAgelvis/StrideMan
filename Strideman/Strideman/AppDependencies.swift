import Foundation

/// Single place where the app decides which concrete implementations to use.
/// Build-time environment checks live here, not in views or view models.
enum AppDependencies {
    /// Created once, then reused.
    ///
    /// `static var` computed the value on every access, so each call built a new
    /// `HealthKitHeartRateService` and a new `HKHealthStore`. It also runs on
    /// every `ContentView` initializer, because `@State`'s default value is an
    /// expression that SwiftUI evaluates before discarding it.
    static let heartRateService: any HeartRateProviding = {
        #if DEBUG && targetEnvironment(simulator)
        return MockHeartRateService()
        #else
        return HealthKitHeartRateService()
        #endif
    }()
}
