import Foundation
import Testing
@testable import Pawkit

struct FeedPageTests {
    private func shop(_ name: String) -> FeedItem {
        .shop(FeedShop(name: name, rating: 5, reviews: 1, products: []))
    }

    private func post() -> FeedItem {
        .post(FeedPost(author: FeedAuthor(name: "A", initials: "A", color: .green), date: .now,
                       slides: [FeedSlide(symbol: "dog.fill", colors: [.green])], caption: "Hi", products: []))
    }

    private func shape(_ pages: [FeedPage]) -> [String] {
        pages.map {
            switch $0 {
            case .single(.post): "post"
            case .single(.shop): "shop"
            case .pair: "pair"
            }
        }
    }

    @Test func consecutiveShopsArePaired() {
        let pages = FeedPage.paginate([post(), shop("A"), shop("B"), post()])
        #expect(shape(pages) == ["post", "pair", "post"])
    }

    @Test func leftoverShopGetsItsOwnPage() {
        let pages = FeedPage.paginate([shop("A"), shop("B"), shop("C"), post(), shop("D")])
        #expect(shape(pages) == ["pair", "shop", "post", "shop"])
    }
}
