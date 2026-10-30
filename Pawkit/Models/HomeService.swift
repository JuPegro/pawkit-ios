import Foundation

/// Tipos de servicio que se muestran en los chips del Inicio.
enum ServiceCategory: CaseIterable, Identifiable {
    case checkup, vaccines, grooming, walking, daycare

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .checkup: "Vet check-up"
        case .vaccines: "Vaccines"
        case .grooming: "Grooming"
        case .walking: "Dog walking"
        case .daycare: "Pet daycare"
        }
    }

    var icon: Iconly {
        switch self {
        case .checkup: .activity
        case .vaccines: .shieldDone
        case .grooming: .star
        case .walking: .paw
        case .daycare: .home
        }
    }
}

/// Servicio recomendado en el Inicio.
struct HomeService: Identifiable {
    let id = UUID()
    let category: ServiceCategory
    let name: LocalizedStringResource
    let provider: String
    let rating: Double
    let reviews: Int
    let distanceKm: Double
    let price: Decimal
    /// Foto del catálogo de assets.
    let photo: String
}

enum HomeCatalog {
    static let services: [HomeService] = [
        HomeService(category: .checkup, name: "Complete check-up", provider: "Dr. Ana Reyes",
                    rating: 4.9, reviews: 583, distanceKm: 0.6, price: 1_800, photo: "max-portrait"),
        HomeService(category: .grooming, name: "Professional grooming", provider: "Happy Tails",
                    rating: 4.8, reviews: 412, distanceKm: 1.2, price: 1_500, photo: "milo-brush"),
        HomeService(category: .walking, name: "Friendly dog walking", provider: "Carlos Méndez",
                    rating: 4.8, reviews: 326, distanceKm: 1.6, price: 600, photo: "lola-harness"),
        HomeService(category: .vaccines, name: "Puppy vaccine plan", provider: "VetPlus Piantini",
                    rating: 4.7, reviews: 211, distanceKm: 2.3, price: 2_400, photo: "lola-portrait"),
        HomeService(category: .daycare, name: "Pet daycare", provider: "Casa Peluda",
                    rating: 4.6, reviews: 154, distanceKm: 3.1, price: 900, photo: "max-smile"),
        HomeService(category: .checkup, name: "Exotic pet check-up", provider: "Exotic Vet Naco",
                    rating: 4.9, reviews: 98, distanceKm: 4.0, price: 2_000, photo: "kiwi-02"),
    ]
}
