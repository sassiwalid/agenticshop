import Catalog
import DesignSystem
import SwiftUI

/// The first screen: every product of the catalog, each one opening its detail.
struct CatalogView: View {
    let catalog: any ProductCatalog

    @State private var products: [Product] = []
    @State private var failed = false
    @State private var isLoading = true
    /// A product id given at launch, `-openProduct mug`, opens its detail at once. Scripts use it to
    /// reach a screen without tapping.
    @State private var path: [Product.ID] =
        UserDefaults.standard.string(forKey: "openProduct").map { [$0] } ?? []

    var body: some View {
        NavigationStack(path: $path) {
            List(products) { product in
                NavigationLink(value: product.id) {
                    ProductRow(product: product)
                }
                .accessibilityIdentifier("product.row.\(product.id)")
            }
            .accessibilityIdentifier("catalog.list")
            .navigationTitle("AgenticShop")
            .navigationDestination(for: Product.ID.self) { id in
                if let product = products.first(where: { $0.id == id }) {
                    ProductDetailView(product: product)
                }
            }
            .overlay {
                if failed {
                    ContentUnavailableView(
                        "The catalog could not be loaded", systemImage: "wifi.slash")
                } else if isLoading {
                    ProgressView()
                } else if products.isEmpty {
                    ContentUnavailableView("The catalog is empty", systemImage: "bag")
                }
            }
            .task {
                defer { isLoading = false }
                do {
                    products = try await catalog.products()
                } catch {
                    failed = true
                }
            }
        }
    }
}

private struct ProductRow: View {
    let product: Product
    private let formatter = PriceFormatter()

    var body: some View {
        HStack {
            Text(product.name)
            Spacer()
            Text(
                formatter.string(
                    amount: product.price.amount, currencyCode: product.price.currencyCode)
            )
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
        .padding(.vertical, Spacing.small)
    }
}
