import Foundation
import Testing
@testable import Pawkit

struct LocalizationTests {
    private func bundle(_ language: String) throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    @Test func englishTranslationsAreBundled() throws {
        let en = try bundle("en")
        #expect(en.localizedString(forKey: "Mascotas", value: nil, table: nil) == "Pets")
        #expect(en.localizedString(forKey: "Reclamar todos: %@", value: nil, table: nil) == "Claim all: %@")
    }

    @Test func pluralsFollowTheCount() throws {
        let en = try bundle("en")
        let es = try bundle("es")
        let enFormat = en.localizedString(forKey: "%lld años", value: nil, table: nil)
        let esFormat = es.localizedString(forKey: "%lld años", value: nil, table: nil)

        #expect(String.localizedStringWithFormat(enFormat, 1) == "1 year")
        #expect(String.localizedStringWithFormat(enFormat, 3) == "3 years")
        #expect(String.localizedStringWithFormat(esFormat, 1) == "1 año")
        #expect(String.localizedStringWithFormat(esFormat, 3) == "3 años")
    }
}
