import UIKit
import Testing
@testable import Pawkit

struct AnatomyIllustrationTests {
    @Test func allViewsUseVectorArtwork() throws {
        for view in DogIllustrationView.allCases {
            #expect(view.assetName.hasSuffix("-vector"))
            let image = try #require(UIImage(named: view.assetName))
            // Proporción de cada vista: lateral horizontal, frente y espalda verticales.
            if view == .left {
                #expect(image.size.width > image.size.height)
            } else {
                #expect(image.size.height > image.size.width)
            }
        }
        // Las imágenes raster anteriores ya no forman parte de la app.
        #expect(UIImage(named: "canine-front-neutral-v2") == nil)
        #expect(UIImage(named: "canine-front-v1") == nil)
    }
}
