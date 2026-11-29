import Foundation
import Catalog

/// The products the app shows until it talks to a backend. The same names as the tests of Catalog.
enum SampleProducts {
    static let all: [Product] = [
        Product(id: "mug", name: "Enamel Mug", price: euros(14), tags: ["kitchen"]),
        Product(id: "poster", name: "Swift Poster", price: euros(22), tags: ["office"]),
        Product(id: "press", name: "Café Press", price: euros(39), tags: ["kitchen"]),
        Product(id: "notebook", name: "Dot Grid Notebook", price: euros(9.5), tags: ["office"]),
        Product(id: "tote", name: "Canvas Tote", price: euros(18), tags: ["bags"]),
    ]

    private static func euros(_ amount: Decimal) -> Money {
        Money(amount: amount, currencyCode: "EUR")
    }
}
