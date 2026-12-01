# Feature specification. Cart screen

Status: specified, not implemented.

## Goal

A customer adds products to the cart from the app, sees what the cart holds and what it costs,
changes quantities, and applies a discount code. The screen shows the cart of
`shopping-cart.md` and the discount of `percentage-discount.md`. It decides nothing they don't.

## Requirements

| Id | Requirement |
|---|---|
| CUI-1 | The product detail has an Add to cart button. Each tap adds one unit of the product to the cart, as CART-1 and CART-2 say. |
| CUI-2 | The catalog has a cart button in its toolbar, which opens the cart. Its accessibility value is the cart's unit count. |
| CUI-3 | The cart shows one row per line, in the order the products were first added, with the product's name, its quantity and the line's amount, unit price times quantity. |
| CUI-4 | A row's quantity changes with a stepper, from 1 to 99, as CART-3 says. Swiping a row shows a Remove button, which removes its line, as CART-4 says. |
| CUI-5 | Under the lines, the cart shows the subtotal and the total. When a discount applies, a line between them shows its percent and the amount it takes off, the subtotal less the total. |
| CUI-6 | A field takes a discount code, from the table below, whatever its case and surrounding spaces. A valid code applies its discount, replaces any other, as DISC-1 says, and empties the field. An unknown code changes nothing, stays in the field, and the screen says the code isn't valid. A button removes the discount, as DISC-6 says. |
| CUI-7 | An empty cart says it's empty, and shows no totals and no code field. |
| CUI-8 | Launched with `-cartContents mug,mug,press`, the app starts with those products in the cart, one unit per id. Launched with `-openCart YES`, it opens on the cart. |

## Discount codes

| Code | Discount |
|---|---|
| `WELCOME10` | 10 percent |
| `TEAM25` | 25 percent |

## Accessibility identifiers

UI tests find elements by these identifiers. `<id>` is a product id, such as `mug`.

| Identifier | Element |
|---|---|
| `product.detail.add` | The Add to cart button of the detail |
| `cart.open` | The cart button of the catalog's toolbar |
| `cart.line.<id>` | A row of the cart |
| `cart.line.<id>.quantity` | The quantity of that row, as a number |
| `cart.line.<id>.amount` | The amount of that row |
| `cart.line.<id>.stepper` | The stepper of that row |
| `cart.line.<id>.remove` | The Remove button a swipe on that row shows |
| `cart.subtotal`, `cart.discount`, `cart.total` | The three amounts under the lines |
| `cart.code`, `cart.code.apply` | The code field and its button |
| `cart.code.error` | The message for a code that isn't valid |
| `cart.discount.remove` | The button that removes the discount |
| `cart.empty` | The message of an empty cart |

## Boundaries

- The screen lives in `App/`. The rules stay in `Packages/ShoppingCart`: the app calls the cart and
  shows what it returns. The subtotal and the total come from the cart, never from the app. A line's
  amount and the discount's amount are a product and a difference of what the cart returns.
- The cart lasts as long as the app runs. Persistence, checkout and accounts are out of scope.
- Every sample product is in euros, so this version shows no message for CART-6.

## Acceptance

- Every requirement has a UI test named after its identifier, such as `test_cui4_`.
- `Scripts/check.sh` passes with `CHECK_APP=1`.
- No file outside `App/` changes.
- The cart with three lines and a discount reads well in light mode, in dark mode and at the
  largest text size. Checked with `Scripts/screenshot.sh`, then by a person.
