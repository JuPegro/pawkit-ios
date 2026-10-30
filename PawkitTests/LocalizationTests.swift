import Foundation
import Testing
@testable import Pawkit

struct LocalizationTests {
    private func bundle(_ language: String) throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    @Test func spanishTranslationsAreBundled() throws {
        let es = try bundle("es")
        #expect(es.localizedString(forKey: "Pets", value: nil, table: nil) == "Mascotas")
        #expect(es.localizedString(forKey: "Search services and products", value: nil, table: nil) == "Buscar servicios y productos")
    }

    @Test func pluralsFollowTheCount() throws {
        let en = try bundle("en")
        let es = try bundle("es")
        let enFormat = en.localizedString(forKey: "%lld years", value: nil, table: nil)
        let esFormat = es.localizedString(forKey: "%lld years", value: nil, table: nil)

        #expect(String.localizedStringWithFormat(enFormat, 1) == "1 year")
        #expect(String.localizedStringWithFormat(enFormat, 3) == "3 years")
        #expect(String.localizedStringWithFormat(esFormat, 1) == "1 año")
        #expect(String.localizedStringWithFormat(esFormat, 3) == "3 años")
    }
}

struct AppLanguageTests {
    @Test func offersTheTranslatedLanguages() {
        #expect(AppLanguage.available.contains("en"))
        #expect(AppLanguage.available.contains("es"))
        #expect(!AppLanguage.available.contains("Base"))
        #expect(AppLanguage.nativeName("es") == "Español")
    }

    @Test func emptyChoiceFollowsThePhone() {
        #expect(AppLanguage.locale(for: "") == .autoupdatingCurrent)
        #expect(AppLanguage.locale(for: "es").identifier == "es")
    }
}

struct GenderLocalizationTests {
    @Test func genderDoesNotReusePetSex() throws {
        let path = try #require(Bundle.main.path(forResource: "es", ofType: "lproj"))
        let es = try #require(Bundle(path: path))
        #expect(es.localizedString(forKey: "gender.female", value: nil, table: nil) == "Femenino")
        #expect(es.localizedString(forKey: "Female", value: nil, table: nil) == "Hembra")
    }
}
