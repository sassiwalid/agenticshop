import Catalog
import Foundation
import ShoppingCart
import Testing

// Test matrix: cart-test-matrix.md. Specification: Documentation/Features/shopping-cart.md.

private let mug = Product(
    id: "mug", name: "Enamel Mug", price: Money(amount: 14, currencyCode: "EUR"))
private let poster = Product(
    id: "poster", name: "Swift Poster", price: Money(amount: 22, currencyCode: "EUR"))
private let mugRepriced = Product(
    id: "mug", name: "Enamel Mug", price: Money(amount: 99, currencyCode: "EUR"))
private let mugInUSD = Product(
    id: "mug", name: "Enamel Mug", price: Money(amount: 14, currencyCode: "USD"))
private let cap = Product(
    id: "cap", name: "Swift Cap", price: Money(amount: 19, currencyCode: "USD"))
private let posterLowercaseEUR = Product(
    id: "poster", name: "Swift Poster", price: Money(amount: 22, currencyCode: "eur"))

private func euros(_ amount: Decimal) -> Money {
    Money(amount: amount, currencyCode: "EUR")
}

// MARK: - CART-1

@Test("CART-1 adds a new product with quantity 1")
func cart1_addsNewProduct() throws {
    var cart = Cart()
    try cart.add(mug)
    #expect(cart.lines.count == 1)
    #expect(cart.lines.first?.product == mug)
    #expect(cart.lines.first?.quantity == 1)
}

// MARK: - CART-2

@Test("CART-2 adding an existing product increments its quantity")
func cart2_incrementsExistingLine() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.add(mug)
    #expect(cart.lines.count == 1)
    #expect(cart.lines.first?.quantity == 2)
}

@Test("CART-2 increment keeps line position")
func cart2_incrementKeepsPosition() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.add(poster)
    try cart.add(mug)
    #expect(cart.lines.map(\.id) == [mug.id, poster.id])
    #expect(cart.lines.map(\.quantity) == [2, 1])
}

@Test("CART-2 same id keeps the first product")
func cart2_sameIDKeepsFirstProduct() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.add(mugRepriced)
    #expect(cart.lines.count == 1)
    #expect(cart.lines.first?.quantity == 2)
    #expect(cart.lines.first?.product == mug)
    #expect(cart.lines.first?.product.price == euros(14))
    #expect(cart.subtotal == euros(28))
}

@Test("CART-2 adding up to 99 is accepted")
func cart2_addingUpTo99Accepted() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.setQuantity(98, for: mug.id)
    try cart.add(mug)
    #expect(cart.lines.first?.quantity == 99)
}

@Test("CART-2 adding beyond 99 is rejected")
func cart2_addingBeyond99Throws() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.add(poster)
    try cart.setQuantity(99, for: mug.id)
    let before = cart
    #expect(throws: CartError.quantityOutOfRange(100)) { try cart.add(mug) }
    #expect(cart == before)
    #expect(cart.lines.map(\.quantity) == [99, 1])
}

// MARK: - CART-3

@Test("CART-3 accepts 1 and 99")
func cart3_acceptsBounds() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.setQuantity(1, for: mug.id)
    #expect(cart.lines.first?.quantity == 1)
    try cart.setQuantity(99, for: mug.id)
    #expect(cart.lines.first?.quantity == 99)
}

@Test("CART-3 rejects 0, -1 and 100", arguments: [0, -1, 100])
func cart3_rejectsOutOfRange(quantity: Int) throws {
    var cart = Cart()
    try cart.add(mug)
    let before = cart
    #expect(throws: CartError.quantityOutOfRange(quantity)) {
        try cart.setQuantity(quantity, for: mug.id)
    }
    #expect(cart == before)
}

@Test("CART-3 setting quantity on an empty cart")
func cart3_setQuantityOnEmptyCartThrows() {
    var cart = Cart()
    #expect(throws: CartError.productNotInCart(id: poster.id)) {
        try cart.setQuantity(2, for: poster.id)
    }
    #expect(cart.lines.isEmpty)
}

@Test("CART-3 setting quantity of a product absent from a non-empty cart")
func cart3_setQuantityMissingProductThrows() throws {
    var cart = Cart()
    try cart.add(mug)
    let before = cart
    #expect(throws: CartError.productNotInCart(id: poster.id)) {
        try cart.setQuantity(2, for: poster.id)
    }
    #expect(cart == before)
    #expect(cart.lines.first?.quantity == 1)
}

@Test("CART-3 missing product takes precedence over invalid quantity")
func cart3_missingProductPrecedesRangeCheck() throws {
    var cart = Cart()
    try cart.add(mug)
    let before = cart
    #expect(throws: CartError.productNotInCart(id: poster.id)) {
        try cart.setQuantity(0, for: poster.id)
    }
    #expect(cart == before)
}

// MARK: - CART-4

@Test("CART-4 removes a line whatever its quantity")
func cart4_removesLine() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.add(poster)
    try cart.setQuantity(5, for: mug.id)
    cart.remove(productID: mug.id)
    #expect(cart.lines.map(\.id) == [poster.id])
    #expect(cart.lines.first?.quantity == 1)
}

@Test("CART-4 removing a line updates counts and subtotal")
func cart4_removeUpdatesTotals() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.setQuantity(3, for: mug.id)
    try cart.add(poster)
    #expect(cart.subtotal == euros(64))
    #expect(cart.unitCount == 4)
    cart.remove(productID: poster.id)
    #expect(cart.productCount == 1)
    #expect(cart.unitCount == 3)
    #expect(cart.subtotal == euros(42))
}

@Test("CART-4 removing a missing product is a no-op")
func cart4_removeMissingIsNoOp() throws {
    var cart = Cart()
    try cart.add(mug)
    let before = cart
    cart.remove(productID: poster.id)
    #expect(cart == before)
}

// MARK: - CART-5

@Test("CART-5 subtotal sums price times quantity")
func cart5_subtotal() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.setQuantity(3, for: mug.id)
    try cart.add(poster)
    #expect(cart.subtotal == euros(64))
}

@Test("CART-5 subtotal is exact in Decimal")
func cart5_subtotalIsExactDecimal() throws {
    let penny = Product(
        id: "penny", name: "Penny Sweet", price: euros(try #require(Decimal(string: "0.1"))))
    var cart = Cart()
    try cart.add(penny)
    try cart.setQuantity(3, for: penny.id)
    #expect(cart.subtotal == euros(try #require(Decimal(string: "0.3"))))
}

// MARK: - CART-6

@Test("CART-6 rejects a product in another currency")
func cart6_rejectsOtherCurrency() throws {
    var cart = Cart()
    try cart.add(mug)
    let before = cart
    #expect(throws: CartError.currencyMismatch(cart: "EUR", product: "USD")) { try cart.add(cap) }
    #expect(cart == before)
}

@Test("CART-6 currency codes are compared case-sensitively")
func cart6_currencyComparisonIsCaseSensitive() throws {
    var cart = Cart()
    try cart.add(mug)
    let before = cart
    #expect(throws: CartError.currencyMismatch(cart: "EUR", product: "eur")) {
        try cart.add(posterLowercaseEUR)
    }
    #expect(cart == before)
}

@Test("CART-6 currency check precedes identity")
func cart6_sameIDOtherCurrencyRejected() throws {
    var cart = Cart()
    try cart.add(mug)
    #expect(throws: CartError.currencyMismatch(cart: "EUR", product: "USD")) {
        try cart.add(mugInUSD)
    }
    #expect(cart.lines.first?.quantity == 1)
    #expect(cart.lines.first?.product.price == euros(14))
}

@Test("CART-6 currency check precedes the quantity limit")
func cart6_currencyCheckPrecedesQuantityLimit() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.setQuantity(99, for: mug.id)
    let before = cart
    #expect(throws: CartError.currencyMismatch(cart: "EUR", product: "USD")) {
        try cart.add(mugInUSD)
    }
    #expect(cart == before)
}

@Test("CART-6 emptied cart accepts another currency")
func cart6_emptiedCartAcceptsNewCurrency() throws {
    var cart = Cart()
    try cart.add(mug)
    cart.remove(productID: mug.id)
    try cart.add(cap)
    #expect(cart.currencyCode == "USD")
    #expect(cart.subtotal == Money(amount: 19, currencyCode: "USD"))
}

// MARK: - CART-7

@Test("CART-7 empty cart")
func cart7_emptyCart() {
    let cart = Cart()
    #expect(cart.productCount == 0)
    #expect(cart.unitCount == 0)
    #expect(cart.subtotal == nil)
    #expect(cart.currencyCode == nil)
}

@Test("CART-7 emptyCart constant is an empty cart")
func cart7_emptyCartConstant() {
    let cart = Cart.emptyCart
    #expect(cart.lines.isEmpty)
    #expect(cart.productCount == 0)
    #expect(cart.unitCount == 0)
    #expect(cart.subtotal == nil)
    #expect(cart.currencyCode == nil)
    #expect(cart == Cart())
}

// MARK: - Vocabulary

@Test("Product count and unit count differ")
func vocabulary_productAndUnitCounts() throws {
    var cart = Cart()
    try cart.add(mug)
    try cart.setQuantity(3, for: mug.id)
    try cart.add(poster)
    #expect(cart.productCount == 2)
    #expect(cart.unitCount == 4)
}
