# Product Requirements Document. Wish List

Status: specified, not implemented.

## 1. Problem

Customers often find products they like but are not ready to buy right away. Today, AgenticShop
has no way to keep those products aside: to come back to one later, the customer must search for
it again. The wish list lets a customer save a product and find it again later without searching.

## 2. Target users

- **Signed-in customers.** They are the only users who own a wish list. Each customer account has
  exactly one.
- **Guests** (customers who are not signed in). They have no wish list. When a guest tries to save
  a product, they are asked to sign in or create an account first.

## 3. Goals

- Let a signed-in customer save a product in one action from the places where they discover
  products.
- Let the customer find all their saved products again in one place.
- Keep the wish list simple: one list, no configuration, managed only by the customer.

### Success measure

The number of customers who have saved at least one product.

## 4. Non-goals for v1

- Wish lists for guests, stored on the device or anywhere else.
- Several wish lists per customer, named lists, or creating, renaming and deleting lists.
- Saving a specific variant (size, color, and so on) instead of the product as a whole.
- Quantities, or the same product saved more than once.
- Saving a product from the shopping cart ("move to wish list").
- Adding a product to the cart directly from the wish list.
- Removing a product from the wish list automatically when it is added to the cart or purchased.
- Sorting or filtering the wish list.
- Showing the date a product was saved.
- Showing the price at the time of saving, or a price-drop indicator.
- Notifications of any kind (price drop, back in stock, reminders).
- Conversion tracking (whether saved products are later bought).
- Real-time synchronization between devices.
- A maximum number of saved products.
- Confirmation or undo when a product is removed.
- Sharing a wish list with other people.
- Merchant or admin features, such as seeing what customers save.

## 5. Vocabulary

- A **wish list** is the set of products a customer has saved. It belongs to one customer account.
- A **saved product** is a product in the wish list. A product is saved as a whole, never as a
  specific variant.
- The **save toggle** is the control that adds a product to the wish list or removes it, and
  shows whether the product is currently saved.
- A **listing** is a page that shows several products: search results or a category page.
- An **out-of-stock** product exists in the catalog but cannot currently be bought.
- A **discontinued** product has been removed from the catalog and no longer has a product detail
  page.

## 6. User flows

### Flow A. A signed-in customer saves a product

1. The customer views a product on its detail page or in a listing.
2. The save toggle shows that the product is not saved.
3. The customer selects the save toggle.
4. A loading indicator is shown while the request is in progress.
5. When the operation is confirmed, the toggle shows that the product is saved.
6. If the operation fails, the toggle keeps showing "not saved" and an error message is shown.

### Flow B. A signed-in customer unsaves a product from a detail page or a listing

1. The save toggle shows that the product is saved.
2. The customer selects the save toggle.
3. The customer is not asked to confirm. A loading indicator is shown while the request is in progress.
4. When the operation is confirmed, the toggle shows that the product is not saved. No undo is
   offered.
5. If the operation fails, the toggle keeps showing "saved" and an error message is shown.

### Flow C. A guest tries to save a product

1. A guest selects the save toggle on a detail page or in a listing.
2. The guest is asked to sign in or create an account.
3. If they sign in or create an account successfully, the product is saved and they return to the
   page they were viewing. If the product was already in their wish list, it stays saved.
4. If they cancel, nothing is saved and they stay on the same page.

### Flow D. A customer views their wish list

1. A signed-in customer opens the Account section and chooses the wish list.
2. The wish list shows the saved products, most recently saved first.
3. Each entry shows the product image, name, current price and availability. An out-of-stock
   product is marked as out of stock. A discontinued product is greyed out and shows
   "No longer available" in place of its price.
4. If the wish list is empty, an empty state explains that no product has been saved yet and
   offers a "Continue shopping" action.

### Flow E. A customer acts on a saved product from the wish list

- Selecting an available or out-of-stock product opens its product detail page.
- Selecting a discontinued product shows "No longer available". No detail page opens.
- Removing a product follows the same behavior as Flow B:
  1. The customer selects the remove control of an entry. They are not asked to confirm.
  2. A loading indicator is shown on that remove control while the request is in progress. The
     entry stays in the wish list.
  3. When the removal is confirmed as completed, the entry leaves the wish list. No undo is
     offered.
  4. If the removal fails, the entry stays in the wish list and an error message is shown.
- A discontinued product is removed the same way as any other product.
- To buy a saved product, the customer opens its detail page, selects any required variant and
  adds it to the cart from there.

## 7. Requirements

### Access and ownership

| Id | Requirement |
|---|---|
| WISH-1 | Each customer account has exactly one wish list. The customer never creates, names or deletes it. |
| WISH-2 | A wish list is visible and changeable only by the customer who owns it. |
| WISH-3 | A guest has no wish list and cannot see one. |
| WISH-4 | The wish list is reached only from the Account section. |

### Saving and unsaving

| Id | Requirement |
|---|---|
| WISH-5 | A save toggle is shown for each product on the product detail page, in search results and on category pages. |
| WISH-6 | No save toggle is offered in the shopping cart. |
| WISH-7 | For a signed-in customer, the save toggle shows "saved" when the product is in their wish list and "not saved" otherwise. |
| WISH-8 | For a guest, including a customer who has just signed out, every save toggle shows "not saved". |
| WISH-9 | Selecting the save toggle of a product that is not saved adds it to the wish list. |
| WISH-10 | Selecting the save toggle of a product that is saved removes it from the wish list. |
| WISH-11 | A product is saved as a whole. Saving never records a variant, even when a variant is selected on the detail page. |
| WISH-12 | A product appears at most once in a wish list. A saved product has no quantity. |
| WISH-13 | There is no limit on the number of products in a wish list. |
| WISH-14 | Saving a product never removes another product from the wish list. |

### Guest flow

| Id | Requirement |
|---|---|
| WISH-15 | When a guest selects a save toggle, they are asked to sign in or create an account, and the product is not saved yet. |
| WISH-16 | After a successful sign-in or account creation started from a save toggle, the product is saved and the customer returns to the page they were viewing. |
| WISH-17 | If the product was already in the customer's wish list, the save that follows sign-in or account creation leaves it saved. It never removes it. |
| WISH-18 | If the guest cancels sign-in or account creation, nothing is saved and they stay on the same page. |

### Confirmation and failures

| Id | Requirement |
|---|---|
| WISH-19 | A save or removal is shown as done (the toggle changes state, or the entry leaves the wish list screen) only after the operation is confirmed as completed. |
| WISH-20 | While a save or removal is in progress, a loading indicator is shown on the control the customer selected. |
| WISH-21 | If a save or removal fails, the previous state is kept and an error message is shown. |
| WISH-22 | Removing a product, from the wish list screen or with the save toggle, never asks the customer to confirm and offers no undo. |

### Wish list screen

| Id | Requirement |
|---|---|
| WISH-23 | Saved products are shown most recently saved first. The order cannot be changed. |
| WISH-24 | Each entry shows the product image, name, price and availability status. For a discontinued product, "No longer available" replaces the price (WISH-34). |
| WISH-25 | The price shown is the current catalog price, displayed the same way as in product listings. It is never the price at the time of saving. |
| WISH-26 | The date a product was saved is not shown. |
| WISH-27 | Each entry offers a way to remove the product from the wish list. |
| WISH-28 | Selecting an entry that is not discontinued opens the product detail page. |
| WISH-29 | The wish list offers no action that adds a product to the cart. |
| WISH-30 | When the wish list is empty, an empty state explains that no product has been saved yet and offers a "Continue shopping" action. |
| WISH-31 | "Continue shopping" takes the customer to the product catalog. |

### Product availability

| Id | Requirement |
|---|---|
| WISH-32 | An out-of-stock product stays in the wish list and is clearly marked as out of stock. |
| WISH-33 | Selecting an out-of-stock product in the wish list opens its product detail page, which shows its availability. |
| WISH-34 | A discontinued product stays in the wish list, greyed out, with the message "No longer available" in place of its price. |
| WISH-35 | Selecting a discontinued product does not open a detail page. It shows "No longer available". |
| WISH-36 | A discontinued product can be removed from the wish list like any other product. |

### Lifetime and independence

| Id | Requirement |
|---|---|
| WISH-37 | A product leaves the wish list only when the customer removes it. Nothing is ever removed automatically, whether discontinued, out of stock, added to the cart or purchased. |
| WISH-38 | Adding a product to the cart or buying it does not change the wish list. |

### Several devices

| Id | Requirement |
|---|---|
| WISH-39 | A customer's wish list is the same on every device where they are signed in to the same account. |
| WISH-40 | A change made on one device is visible on another device the next time the wish list or a listing is loaded there. Real-time updates are not required. |

### Measurement

| Id | Requirement |
|---|---|
| WISH-41 | It is possible to know the number of customers who have at least one saved product. |

## 8. Acceptance criteria

Each criterion is written as Given / When / Then and names the requirements it checks.

| Id | Criterion | Checks |
|---|---|---|
| AC-1 | Given a new customer account, when the customer opens the wish list from the Account section, then it exists, contains no products and shows the empty state with "Continue shopping". | WISH-1, WISH-4, WISH-30 |
| AC-2 | Given the empty state, when the customer selects "Continue shopping", then the product catalog opens. | WISH-31 |
| AC-3 | Given a signed-in customer and an unsaved product, when they select its save toggle on the detail page, in search results or on a category page, then the toggle shows "saved" after confirmation and the product appears first in the wish list. | WISH-5, WISH-9, WISH-19, WISH-23 |
| AC-4 | Given a saved product, when the customer selects its save toggle, then the toggle shows "not saved" after confirmation, the product is no longer in the wish list, the customer was not asked to confirm, and no undo is offered. | WISH-10, WISH-19, WISH-22 |
| AC-5 | Given a product saved from a listing, when the customer views it in search results, on a category page and on its detail page, then every toggle shows "saved". | WISH-7 |
| AC-6 | Given a product with variants, when the customer selects a variant on the detail page and saves the product, then the wish list holds the product with no variant. | WISH-11 |
| AC-7 | Given a saved product, when the customer looks at the wish list, then it appears exactly once and has no quantity. | WISH-12 |
| AC-8 | Given products saved in the order P1, P2, P3, when the customer opens the wish list, then they are shown P3, P2, P1 and no sorting option is offered. | WISH-23 |
| AC-9 | Given a wish list with many products, when the customer saves another product, then it is added and no product is removed. | WISH-13, WISH-14 |
| AC-10 | Given a guest, when they select a save toggle, then they are asked to sign in or create an account, and nothing is saved yet. | WISH-3, WISH-15 |
| AC-11 | Given a guest asked to sign in after selecting a save toggle, when they sign in successfully, then the product is saved and they are back on the same page with the toggle showing "saved". | WISH-16 |
| AC-12 | Given a guest asked to sign in after selecting a save toggle, when they create an account instead, then the product is saved and they are back on the same page. | WISH-16 |
| AC-13 | Given a guest whose account already has product P saved, when they select P's save toggle and sign in, then P is still saved. | WISH-17 |
| AC-14 | Given a guest asked to sign in, when they cancel, then nothing is saved and they are on the same page. | WISH-18 |
| AC-15 | Given a signed-in customer with saved products, when they sign out, then every save toggle shows "not saved". | WISH-8 |
| AC-16 | Given a save or a removal in progress, with the save toggle or from the wish list screen, when the request has not completed, then a loading indicator is shown on the selected control, the toggle has not changed and the wish list entry is still shown. | WISH-19, WISH-20 |
| AC-17 | Given a save or a removal that fails, when the failure occurs, then the toggle or the wish list keeps its previous state and an error message is shown. | WISH-21 |
| AC-18 | Given a wish list entry, when the customer removes it from the wish list screen, then the customer is not asked to confirm, it disappears once the removal is confirmed as completed, and no undo is offered. | WISH-19, WISH-22, WISH-27 |
| AC-19 | Given a saved product, when the customer views its entry, then it shows the image, name, price and availability status, and no save date. | WISH-24, WISH-26 |
| AC-20 | Given a saved product whose catalog price changed since it was saved, when the customer opens the wish list, then the entry shows the new price in the same format as in listings. | WISH-25 |
| AC-21 | Given a wish list entry, when the customer looks for an add-to-cart action, then there is none. Selecting the entry, when the product is not discontinued, opens the detail page. | WISH-28, WISH-29 |
| AC-22 | Given the shopping cart, when the customer views it, then it offers no save toggle. | WISH-6 |
| AC-23 | Given a saved product that goes out of stock, when the customer opens the wish list, then the product is still there, marked as out of stock, and selecting it opens its detail page showing its availability. | WISH-32, WISH-33 |
| AC-24 | Given a saved product that is discontinued, when the customer opens the wish list, then the product is still there, greyed out, with "No longer available" and no price. | WISH-34 |
| AC-25 | Given a discontinued saved product, when the customer selects it, then no detail page opens and "No longer available" is shown. When they remove it, it leaves the wish list. | WISH-35, WISH-36 |
| AC-26 | Given a saved product, when the customer adds it to the cart and completes a purchase, then it is still in the wish list. | WISH-37, WISH-38 |
| AC-27 | Given a customer signed in on two devices, when they save a product on the first and then load the wish list or a listing containing that product on the second, then the product is in the wish list and its save toggle shows "saved". | WISH-39, WISH-40 |
| AC-28 | Given two customers, when one saves products, then the other's wish list does not change and cannot be viewed by the first. | WISH-2 |
| AC-29 | Given customers with and without saved products, when the success measure is read, then it counts only the customers with at least one saved product. | WISH-41 |

## 9. Open questions

| Id | Question |
|---|---|
| OQ-1 | **Country or currency restrictions.** How is a saved product shown when it is no longer sold in the customer's country or currency? Can it still be opened, and does it show a price? |
| OQ-2 | **Account deletion.** What happens to the wish list when the customer's account is deleted? The answer must follow the account deletion and data-retention policies, which are not yet defined for this feature. |
| OQ-3 | **Re-saving a removed product.** When a customer removes a product and saves it again later, does it move to the top of the wish list (the save time is the latest one)? The newest-first rule suggests yes, but this was not confirmed. |
| OQ-4 | **Partially available products.** Since the whole product is saved, how is availability shown when only some of its variants are out of stock? Is it "out of stock" only when every variant is? |
| OQ-5 | **Wish list fails to load.** What does the customer see when the wish list screen itself cannot be loaded (for example, no connection)? Only failures to save and to remove were specified. |
| OQ-6 | **Automatic save after sign-in fails.** If the automatic save in WISH-16 fails, is the WISH-21 error behavior enough, or does the customer need a specific message explaining that they are signed in but the product was not saved? |
| OQ-7 | **Discontinued products in listings.** A discontinued product has no detail page and should not appear in listings, so it cannot be saved. Confirm that no save toggle is ever shown for a discontinued product. |
| OQ-8 | **Measurement period.** Is the success measure a running total, or counted over a period (per week, per month)? Is there a target value? |
| OQ-9 | **Long lists.** With no limit on size, how a long wish list is presented (all at once or loaded progressively) is left to design. Confirm that there is no product constraint. |
| OQ-10 | **Wording and visual design.** The empty state wording, error messages and the look of the toggle and of greyed-out entries are left to the design team. "No longer available" is the only required wording. |
