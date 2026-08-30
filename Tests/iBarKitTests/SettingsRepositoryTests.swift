import XCTest
@testable import iBarKit

final class SettingsRepositoryTests: XCTestCase {
    func testRepositoryRoundTripsSettings() throws {
        let suiteName = "SettingsRepositoryTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let repository = UserDefaultsSettingsRepository(defaults: defaults)
        var expected = AppSettings.defaults
        expected.iconStyle = .transparent
        expected.autoHideDelay = 12
        expected.revealOnMenuBarHover = true
        expected.hotKey = .controlOptionB

        repository.save(expected)

        XCTAssertEqual(repository.load(), expected)
    }

    func testRepositoryFallsBackToDefaultsForCorruptData() throws {
        let suiteName = "SettingsRepositoryTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(Data("not-json".utf8), forKey: "ibar_new.settings.v1")

        let repository = UserDefaultsSettingsRepository(defaults: defaults)

        XCTAssertEqual(repository.load(), .defaults)
    }

    func testDecoderMigratesSettingsWrittenBeforeSpacingWasAdded() throws {
        let oldJSON = Data(#"{"mode":"normal","iconStyle":"dot","autoHideDelay":9}"#.utf8)

        let decoded = try JSONDecoder().decode(AppSettings.self, from: oldJSON)

        XCTAssertEqual(decoded.mode, .normal)
        XCTAssertEqual(decoded.iconStyle, .dot)
        XCTAssertEqual(decoded.autoHideDelay, 9)
        XCTAssertEqual(decoded.spacing, .systemDefault)
        XCTAssertFalse(decoded.hasCompletedInitialLayout)
    }

    func testSpacingPresetsMapToSystemValues() {
        XCTAssertNil(MenuBarSpacing.systemDefault.spacingValue)
        XCTAssertEqual(MenuBarSpacing.compact.spacingValue, 8)
        XCTAssertEqual(MenuBarSpacing.small.selectionPaddingValue, 3)
        XCTAssertEqual(MenuBarSpacing.none.spacingValue, 0)
        XCTAssertEqual(MenuBarSpacing.none.selectionPaddingValue, 0)
    }

    func testNewInstallDefaultsToAggregateMode() {
        XCTAssertEqual(AppSettings.defaults.mode, .aggregate)
    }
}
