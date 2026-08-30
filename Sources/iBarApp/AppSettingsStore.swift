import Combine
import Foundation
import iBarKit

@MainActor
final class AppSettingsStore: ObservableObject {
    @Published var settings: AppSettings {
        didSet {
            if shouldPersistChanges {
                repository.save(settings)
            }
            onChange?(settings)
        }
    }

    var onChange: ((AppSettings) -> Void)?

    private let repository: SettingsRepository
    private var shouldPersistChanges = true

    init(repository: SettingsRepository = UserDefaultsSettingsRepository()) {
        self.repository = repository
        var initialSettings = repository.load()
        initialSettings.revealState = .collapsed
        self.settings = initialSettings
    }

    func update(_ body: (inout AppSettings) -> Void) {
        var copy = settings
        body(&copy)
        if copy != settings {
            settings = copy
        }
    }

    func updateTransient(_ body: (inout AppSettings) -> Void) {
        let previousPersistenceValue = shouldPersistChanges
        shouldPersistChanges = false
        defer { shouldPersistChanges = previousPersistenceValue }
        update(body)
    }

    func setPersistenceEnabled(_ isEnabled: Bool) {
        shouldPersistChanges = isEnabled
    }
}
