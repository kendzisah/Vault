import Foundation
import Observation
import SwiftData

// §5.11 — lets the app swap to an in-memory demo container without restarting.
// VaultApp passes `host.current` to .modelContainer(...).
@Observable
@MainActor
final class ModelContainerHost {

    let real: ModelContainer
    private(set) var current: ModelContainer
    private(set) var demo: ModelContainer?

    init(real: ModelContainer) {
        self.real = real
        self.current = real
    }

    func switchToDemo(seeded: Bool = true) {
        do {
            let demoContainer = try DemoDataProvider.makeContainer()
            if seeded {
                DemoDataProvider.seed(into: demoContainer.mainContext)
            }
            demo = demoContainer
            current = demoContainer
        } catch {
            // If we can't build the demo container, stay on real.
        }
    }

    func switchToReal() {
        demo = nil
        current = real
    }
}
