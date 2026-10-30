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
                    rating: 4.9, reviews: 583, distanceKm: 0.6, price: 30, photo: "service-checkup"),
        HomeService(category: .grooming, name: "Professional grooming", provider: "Happy Tails",
                    rating: 4.8, reviews: 412, distanceKm: 1.2, price: 25, photo: "service-grooming"),
        HomeService(category: .walking, name: "Friendly dog walking", provider: "Carlos Méndez",
                    rating: 4.8, reviews: 326, distanceKm: 1.6, price: 18, photo: "service-walking"),
        HomeService(category: .vaccines, name: "Puppy vaccine plan", provider: "VetPlus Piantini",
                    rating: 4.7, reviews: 211, distanceKm: 2.3, price: 40, photo: "service-vaccines"),
        HomeService(category: .daycare, name: "Pet daycare", provider: "Casa Peluda",
                    rating: 4.6, reviews: 154, distanceKm: 3.1, price: 15, photo: "service-daycare"),
        HomeService(category: .checkup, name: "Exotic pet check-up", provider: "Exotic Vet Naco",
                    rating: 4.9, reviews: 98, distanceKm: 4.0, price: 35, photo: "service-exotic"),
    ]
}
