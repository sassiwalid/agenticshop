# Shopping Cart: implementation plan

Spec: `Documentation/Features/shopping-cart.md` · Tests: [`cart-test-matrix.md`](cart-test-matrix.md)

## Goal and scope
Build the cart as a value type named `Cart` in the `ShoppingCart` module (`Packages/ShoppingCart`). It holds lines (a product and a quantity), counts products and units, and computes a subtotal in one currency. Persistence and UI are out of scope.

**Files allowed to change:** `Packages/ShoppingCart/**`, plus a `ShoppingCartTests` target in `Package.swift`. Nothing else changes, and that includes the spec's status line.

## Constraints
- **Names:** the module and the library stay `ShoppingCart`, and the test target is `ShoppingCartTests`. Only the domain type is named `Cart`.
- **Dependencies:** ShoppingCart depends only on `Catalog`, which is already declared. Do not add `Networking`, `Checkout` or `Account`. `Checkout` already imports ShoppingCart and must keep building.
- **Money:** prices use `Money` with `Decimal`, never `Double`. `Money` has no `+`, and Catalog must not change, so the subtotal is added up in `Decimal` inside ShoppingCart. Fractional values, in tests too, are built with `Decimal(string:)`, never with floating-point literals.
- **Identifiers:** a product is referred to by `Product.ID`, the identifier type that `Identifiable` gives `Product` (today it is `String`). Currency codes stay `String`, as in `Money.currencyCode`.
- **Swift 6:** every public type is `Sendable`. Nothing is `Codable`.
- **Tests:** written with Swift Testing (`@Test`, `#expect`), before the implementation.

## Public API
```swift
public enum CartError: Error, Sendable, Equatable {
    case quantityOutOfRange(Int)                    // carries the rejected value
    case currencyMismatch(cart: String, product: String)
    case productNotInCart(id: Product.ID)
}

public struct CartLine: Sendable, Equatable, Identifiable {
    public let product: Product                     // first instance added is kept
    public internal(set) var quantity: Int
    public var id: Product.ID { product.id }
}

public struct Cart: Sendable, Equatable {
    public static let quantityRange = 1...99
    public private(set) var lines: [CartLine]       // insertion order
    public init()

    public var currencyCode: String? { get }        // derived from lines; nil when empty
    public var productCount: Int { get }            // number of lines
    public var unitCount: Int { get }               // sum of quantities
    public var subtotal: Money? { get }             // nil when empty

    public mutating func add(_ product: Product) throws
    public mutating func setQuantity(_ quantity: Int, for id: Product.ID) throws  // cart.setQuantity(3, for: mug.id)
    public mutating func remove(productID id: Product.ID)
}
```

**Responsibilities and order of checks**
- `add`: (1) currency check, then (2) look up the id. If the id exists, increment, keeping the stored product and its position, and reject a result above 99. If not, append a line with quantity 1.
- `setQuantity`: (1) the product must exist, then (2) the quantity must be within 1...99.
- `remove`: deletes the line whatever its quantity. It does nothing if the product is absent.
- Every check runs before the cart changes, so after any throw the cart is unchanged.

## Decisions (agreed)
| # | Decision |
|---|---|
| D1 | `add` on a line already at 99 throws `.quantityOutOfRange(100)`. The quantity is never capped. |
| D2 | The currency is derived from the lines. An emptied cart has none and accepts any currency. |
| D3 | When the id is the same, the first `Product` and its price are kept. Only the quantity changes. |
| D4 | `setQuantity` on a missing product throws `.productNotInCart`. `remove` on a missing product does nothing. |
| D5 | Quantity 0 is invalid. Use `remove` to delete a line. |
| D6 | A line is identified by `Product.id` (of type `Product.ID`) only. |
| D7 | Insertion order is preserved. Incrementing a line does not move it. |
| D8 | The subtotal is an exact `Decimal` sum, with no rounding. Currency codes are compared as exact, case-sensitive `String`s, so `"EUR"` ≠ `"eur"`, which is a mismatch. They are not normalised and not checked against ISO 4217. |
| D9 | `subtotal` is `Money?` and is `nil` when the cart is empty. |
| D10 | Tests use `@Test("CART-n …")` with function names like `cart1_addsNewProduct`. |
| D11 | Nothing is `Codable`. |
| D12 | `add` checks the currency before the id. The same id in another currency is rejected. |
| D13 | `setQuantity` checks that the product exists before it checks the range. |

## Steps
1. Add the `ShoppingCartTests` test target to `Package.swift`.
2. Write `Packages/ShoppingCart/Tests/ShoppingCartTests.swift` from the test matrix. It fails to compile, as expected.
3. Replace the placeholder `Packages/ShoppingCart/Sources/ShoppingCart.swift` with `Packages/ShoppingCart/Sources/Cart.swift`, which holds `CartError`, `CartLine` and `Cart`. Delete the placeholder.
4. Run the tests until they all pass.

## Validation
**Tests**
- `swift test --filter ShoppingCartTests`: every test in the matrix passes
- `swift test`: the full suite passes and Checkout still builds

**Changed files.** Run these before staging anything, because staging turns the delete and add into a rename. Git reports two kinds of change, and `git diff` alone shows only the first:

| Kind | Command | Expected |
|---|---|---|
| Changes to tracked files | `git diff --name-status HEAD` | `M Package.swift` and `D Packages/ShoppingCart/Sources/ShoppingCart.swift` |
| New, untracked files | `git ls-files --others --exclude-standard` | `Packages/ShoppingCart/Sources/Cart.swift`, `Packages/ShoppingCart/Tests/ShoppingCartTests.swift`, and the planning documents `cart-plan.md` and `cart-test-matrix.md` |

- The planning documents are expected untracked files at the repository root. They are not part of the feature: either commit them separately or leave them out of the feature commit.
- To find unexpected changes, run this. It must print nothing:
  ```bash
  git status --porcelain --untracked-files=all | grep -vE '^.. (Package\.swift|Packages/ShoppingCart/.+|cart-plan\.md|cart-test-matrix\.md)$'
  ```
- `git diff Package.swift` must show exactly one added line, the `ShoppingCartTests` test target, and nothing else.
