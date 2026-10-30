import Foundation
import Testing
@testable import Pawkit

struct FeedPageTests {
    private func shop(_ name: String) -> FeedItem {
        .shop(FeedShop(name: name, rating: 5, reviews: 1, products: []))
    }

    private func post(_ layout: FeedPost.Layout = .full) -> FeedItem {
        .post(FeedPost(layout: layout, author: FeedAuthor(name: "A", initials: "A", color: .green), date: .now,
                       slides: [FeedSlide(symbol: "dog.fill", colors: [.green])], caption: "Hi"))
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

    @Test func mediumPostsArePairedLikeShops() {
        let pages = FeedPage.paginate([post(), post(.medium), post(.medium), post(.medium), shop("A")])
        #expect(shape(pages) == ["post", "pair", "pair"])
    }

    @Test func leftoverShopGetsItsOwnPage() {
        let pages = FeedPage.paginate([shop("A"), shop("B"), shop("C"), post(), shop("D")])
        #expect(shape(pages) == ["pair", "shop", "post", "shop"])
    }
}
