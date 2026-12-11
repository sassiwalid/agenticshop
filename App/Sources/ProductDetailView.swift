import Catalog
import DesignSystem
import SwiftUI

/// One product: its name, its price and its tags.
struct ProductDetailView: View {
    let product: Product
    private let formatter = PriceFormatter()

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Text(product.name)
                .font(.largeTitle.bold())
                .accessibilityIdentifier("product.detail.name")
            Text(
                formatter.string(
                    amount: product.price.amount, currencyCode: product.price.currencyCode)
            )
            .font(.title2)
            .monospacedDigit()
            .accessibilityIdentifier("product.detail.price")
            if !product.tags.isEmpty {
                Text(product.tags.joined(separator: ", "))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("product.detail.tags")
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.large)
        .navigationBarTitleDisplayMode(.inline)
    }
}
