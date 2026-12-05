# Shopping Cart: test matrix

Plan: [`cart-plan.md`](cart-plan.md) · File: `Packages/ShoppingCart/Tests/ShoppingCartTests.swift` · Swift Testing

## Fixtures
| Name | id | Price |
|---|---|---|
| `mug` | `mug` | EUR 14 |
| `poster` | `poster` | EUR 22 |
| `mugRepriced` | `mug` | EUR 99 |
| `mugInUSD` | `mug` | USD 14 |
| `cap` | `cap` | USD (any amount) |
| `penny` | `penny` | EUR 0.1. Built inside its test as `Money(amount: try #require(Decimal(string: "0.1")), currencyCode: "EUR")` |
| `posterLowercaseEUR` | `poster` | `eur` 22 (code is lower case) |

Conventions:
- The type under test is `Cart` (module `ShoppingCart`). A test starts with `var cart = Cart()`.
- "Cart unchanged" means `let before = cart` is taken just before the call, and after the throw `#expect(cart == before)`. That compares every line, quantity, stored product and the order.
- Fractional amounts, both fixtures and expected values, are built with `Decimal(string:)` and unwrapped with `#require`. Never use a floating-point literal such as `0.1`, because it goes through `Double` and is not exact. Integer literals such as `14` are exact and may stay.
- Missing-product errors use the fixture's id, `.productNotInCart(id: poster.id)`, whose type is `Product.ID`.

## Tests
| Req. | Display name → function | Setup and action | Expected | Decisions |
|---|---|---|---|---|
| CART-1 | `CART-1 adds a new product with quantity 1` → `cart1_addsNewProduct` | add mug | one line, quantity 1 | |
| CART-2 | `CART-2 adding an existing product increments its quantity` → `cart2_incrementsExistingLine` | add mug twice | one line, quantity 2 | |
| CART-2 | `CART-2 increment keeps line position` → `cart2_incrementKeepsPosition` | add mug, poster, mug | order is [mug, poster] | D7 |
| CART-2 | `CART-2 same id keeps the first product` → `cart2_sameIDKeepsFirstProduct` | add mug, then mugRepriced | quantity 2, stored price 14, subtotal EUR 28 | D3, D6 |
| CART-2 | `CART-2 adding up to 99 is accepted` → `cart2_addingUpTo99Accepted` | set mug to 98, then add mug | quantity 99, no throw | D1 |
| CART-2 | `CART-2 adding beyond 99 is rejected` → `cart2_addingBeyond99Throws` | add mug and poster, set mug to 99, `before = cart`, then add mug | throws `.quantityOutOfRange(100)`, and `cart == before` (mug still 99, poster still 1, order and subtotal unchanged) | D1 |
| CART-3 | `CART-3 accepts 1 and 99` → `cart3_acceptsBounds` | set mug to 1, then to 99 | each value is stored | |
| CART-3 | `CART-3 rejects 0, -1 and 100` → `cart3_rejectsOutOfRange` | set mug to 0, -1, 100 | each throws `.quantityOutOfRange(value)`, cart unchanged | D5 |
| CART-3 | `CART-3 setting quantity on an empty cart` → `cart3_setQuantityOnEmptyCartThrows` | empty cart, `setQuantity(2, for: poster.id)` | throws `.productNotInCart(id: poster.id)`, cart still empty | D4 |
| CART-3 | `CART-3 setting quantity of a product absent from a non-empty cart` → `cart3_setQuantityMissingProductThrows` | cart with mug only, `setQuantity(2, for: poster.id)` | throws `.productNotInCart(id: poster.id)`, cart unchanged (mug still 1) | D4 |
| CART-3 | `CART-3 missing product takes precedence over invalid quantity` → `cart3_missingProductPrecedesRangeCheck` | cart with mug only, `setQuantity(0, for: poster.id)` | throws `.productNotInCart(id: poster.id)` and not `.quantityOutOfRange`, cart unchanged | D13 |
| CART-4 | `CART-4 removes a line whatever its quantity` → `cart4_removesLine` | mug at 5, poster, then remove mug | mug gone, other lines kept in order | |
| CART-4 | `CART-4 removing a line updates counts and subtotal` → `cart4_removeUpdatesTotals` | add mug, `setQuantity(3)` on mug, add poster (EUR 64, 4 units), then remove poster | `productCount == 1`, `unitCount == 3`, subtotal EUR 42 | |
| CART-4 | `CART-4 removing a missing product is a no-op` → `cart4_removeMissingIsNoOp` | cart with mug, then remove poster | cart unchanged | D4 |
| CART-5 | `CART-5 subtotal sums price times quantity` → `cart5_subtotal` | mug ×3, poster ×1 | subtotal EUR 64 | |
| CART-5 | `CART-5 subtotal is exact in Decimal` → `cart5_subtotalIsExactDecimal` | penny (`Decimal(string: "0.1")`) with `setQuantity(3)` | `subtotal == Money(amount: try #require(Decimal(string: "0.3")), currencyCode: "EUR")`, exact and not rounded | D8 |
| CART-6 | `CART-6 rejects a product in another currency` → `cart6_rejectsOtherCurrency` | cart with mug (EUR), then add cap | throws `.currencyMismatch(cart: "EUR", product: "USD")`, cart unchanged | |
| CART-6 | `CART-6 currency codes are compared case-sensitively` → `cart6_currencyComparisonIsCaseSensitive` | cart with mug (`EUR`), then add posterLowercaseEUR (`eur`) | throws `.currencyMismatch(cart: "EUR", product: "eur")`, cart unchanged | D8 |
| CART-6 | `CART-6 currency check precedes identity` → `cart6_sameIDOtherCurrencyRejected` | cart with mug (EUR), then add mugInUSD | throws `.currencyMismatch(cart: "EUR", product: "USD")`, quantity 1, price EUR 14 | D12 |
| CART-6 | `CART-6 currency check precedes the quantity limit` → `cart6_currencyCheckPrecedesQuantityLimit` | set mug (EUR) to 99, then add mugInUSD | throws `.currencyMismatch(cart: "EUR", product: "USD")` and not `.quantityOutOfRange(100)`, cart unchanged | D12, D1 |
| CART-6 | `CART-6 emptied cart accepts another currency` → `cart6_emptiedCartAcceptsNewCurrency` | add mug, remove mug, add cap | `currencyCode == "USD"` | D2 |
| CART-7 | `CART-7 empty cart` → `cart7_emptyCart` | `Cart()` | `productCount == 0`, `unitCount == 0`, `subtotal == nil`, `currencyCode == nil` | D9 |
| Vocabulary | `Product count and unit count differ` → `vocabulary_productAndUnitCounts` | lines with quantities 3 and 1 | `productCount == 2`, `unitCount == 4` | |

## Coverage check
| Requirement / decision | Tests |
|---|---|
| CART-1 | cart1_addsNewProduct |
| CART-2 | cart2_incrementsExistingLine, cart2_incrementKeepsPosition, cart2_sameIDKeepsFirstProduct, cart2_addingUpTo99Accepted, cart2_addingBeyond99Throws |
| CART-3 | cart3_acceptsBounds, cart3_rejectsOutOfRange, cart3_setQuantityOnEmptyCartThrows, cart3_setQuantityMissingProductThrows, cart3_missingProductPrecedesRangeCheck |
| CART-4 | cart4_removesLine, cart4_removeUpdatesTotals, cart4_removeMissingIsNoOp |
| CART-5 | cart5_subtotal, cart5_subtotalIsExactDecimal, cart4_removeUpdatesTotals |
| CART-6 | cart6_rejectsOtherCurrency, cart6_currencyComparisonIsCaseSensitive, cart6_sameIDOtherCurrencyRejected, cart6_currencyCheckPrecedesQuantityLimit, cart6_emptiedCartAcceptsNewCurrency |
| CART-7 | cart7_emptyCart |
| D1 · D2 · D3 · D4 | cart2_addingUpTo99Accepted, cart2_addingBeyond99Throws · cart6_emptiedCartAcceptsNewCurrency · cart2_sameIDKeepsFirstProduct · cart3_setQuantityOnEmptyCartThrows, cart3_setQuantityMissingProductThrows, cart4_removeMissingIsNoOp |
| D5 · D6 · D7 · D8 | cart3_rejectsOutOfRange · cart2_sameIDKeepsFirstProduct · cart2_incrementKeepsPosition · cart5_subtotalIsExactDecimal, cart6_currencyComparisonIsCaseSensitive |
| D9 · D12 · D13 | cart7_emptyCart · cart6_sameIDOtherCurrencyRejected, cart6_currencyCheckPrecedesQuantityLimit · cart3_missingProductPrecedesRangeCheck |
| D10 · D11 | naming convention of every test · a design constraint, not tested |
