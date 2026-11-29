import Catalog
import SwiftUI

/// The app shell. It owns no logic of its own: every screen reads a feature library.
@main
struct AgenticShopApp: App {
    private let catalog: any ProductCatalog = InMemoryProductCatalog(products: SampleProducts.all)

    var body: some Scene {
        WindowGroup {
            CatalogView(catalog: catalog)
        }
    }
}
