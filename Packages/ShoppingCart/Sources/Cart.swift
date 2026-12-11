import Catalog
import Foundation

// Specification: Documentation/Features/shopping-cart.md (CART-1 to CART-7).

/// Why a change to a cart was rejected. A rejected change leaves the cart as it was.
public enum CartError: Error, Sendable, Equatable {
    /// The resulting quantity is outside `Cart.quantityRange`. Carries the rejected value.
    case quantityOutOfRange(Int)
    /// The product's currency differs from the cart's. Codes are compared exactly, case included.
    case currencyMismatch(cart: String, product: String)
    /// No line in the cart has this product identifier.
    case productNotInCart(id: Product.ID)
}

/// One product with a quantity.
public struct CartLine: Sendable, Equatable, Identifiable {
    /// The first instance added under this identifier. Later additions do not replace it.
    public let product: Product
    public internal(set) var quantity: Int

    public var id: Product.ID { product.id }

    init(product: Product, quantity: Int) {
        self.product = product
        self.quantity = quantity
    }
}

/// The products a customer collects before paying, as a value type.
public struct Cart: Sendable, Equatable {
    /// The quantities a line may have.
    public static let quantityRange = 1...99

    /// A cart with no lines (CART-7).
    // swift-format-ignore: DontRepeatTypeInStaticProperties
    public static let emptyCart = Cart()

    /// The lines, in the order their products were first added.
    public private(set) var lines: [CartLine] = []

    public init() {}

    /// The currency shared by every line, or `nil` when the cart is empty.
    public var currencyCode: String? {
        lines.first?.product.price.currencyCode
    }

    /// The number of lines.
    public var productCount: Int {
        lines.count
    }

    /// The sum of the quantities of all lines.
    public var unitCount: Int {
        lines.reduce(0) { $0 + $1.quantity }
    }

    /// The sum of unit price times quantity over all lines, or `nil` when the cart is empty.
    /// Exact `Decimal` arithmetic, not rounded.
    public var subtotal: Money? {
        guard let currencyCode else { return nil }
        let amount = lines.reduce(Decimal(0)) {
            $0 + $1.product.price.amount * Decimal($1.quantity)
        }
        return Money(amount: amount, currencyCode: currencyCode)
    }

    /// Adds one unit of `product`: a new line with quantity 1, or one more on its existing line.
    /// - Throws: `.currencyMismatch` if the product's currency is not the cart's, checked first;
    ///   `.quantityOutOfRange` if its line would go above 99.
    public mutating func add(_ product: Product) throws {
        let productCurrency = product.price.currencyCode
        if let currencyCode, currencyCode != productCurrency {
            throw CartError.currencyMismatch(cart: currencyCode, product: productCurrency)
        }
        if let index = lines.firstIndex(where: { $0.id == product.id }) {
            let newQuantity = lines[index].quantity + 1
            guard Self.quantityRange.contains(newQuantity) else {
                throw CartError.quantityOutOfRange(newQuantity)
            }
            lines[index].quantity = newQuantity
        } else {
            lines.append(CartLine(product: product, quantity: 1))
        }
    }

    /// Sets the quantity of the line for `id`.
    /// - Throws: `.productNotInCart` if no line has this identifier, checked first;
    ///   `.quantityOutOfRange` if `quantity` is outside 1...99.
    public mutating func setQuantity(_ quantity: Int, for id: Product.ID) throws {
        guard let index = lines.firstIndex(where: { $0.id == id }) else {
            throw CartError.productNotInCart(id: id)
        }
        guard Self.quantityRange.contains(quantity) else {
            throw CartError.quantityOutOfRange(quantity)
        }
        lines[index].quantity = quantity
    }

    /// Removes the line for `id`, whatever its quantity. Does nothing if there is no such line.
    public mutating func remove(productID id: Product.ID) {
        lines.removeAll { $0.id == id }
    }
}
