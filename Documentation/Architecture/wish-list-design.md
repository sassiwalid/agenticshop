# Wish List: system design proposal

Status: proposed, revision 3, not approved. Revision 2 answers the design review findings F1 to F8,
and revision 3 the consistency review findings R1 to R7 (see [Revision history](#revision-history)).
The corrections of revision 3 are proposals: none is approved until the approver named in
section 7 accepts it.

Specification: [Documentation/Features/wish-list.md](../Features/wish-list.md) (WISH-1 to WISH-41).

This proposal is based on the PRD and on the current codebase: `Package.swift`, the
[architecture overview](overview.md), [ADR 0001](../ADRs/0001-one-package-with-feature-targets.md),
the sources under `Packages/` and the app shell under `App/`. It is a system design, not an
implementation plan.

## 0. What the codebase gives us, and what it lacks

The design depends heavily on these gaps, so they come first.

| Area | What exists | What the Wish List needs that is missing |
|---|---|---|
| Identity | `Account` contains only `Customer(id, displayName)` and depends on nothing. | Sign-in, account creation, sign-out, a session, a token. **Nothing exists for authentication.** |
| Networking | `HTTPRequest` has only a `path`. `HTTPClient.send` exists. `StubHTTPClient` answers from a table keyed on the path alone and has no state. | HTTP method (PUT/DELETE), request body, authenticated requests. A test double that tells a PUT from a DELETE on the same path and can answer a sequence (save, then load). |
| Catalog | `Product(id, name, price: Money, tags)`, with a required price that `Cart`, `CatalogView` and `ProductDetailView` rely on. `ProductCatalog.products()` fetches the whole list, and `product(id:)` filters it. | Product image and availability (available or out of stock), variants (WISH-11 talks about them, but `Product` has none), a way to fetch one product, search and category queries. |
| UI | `App/` has only `CatalogView` (the full catalog) and `ProductDetailView`, which takes a full `Product`. The shell "owns no logic of its own" (`AgenticShopApp.swift`). | Search results, category pages, an Account section, a sign-in screen. |
| Backend | The app runs on `InMemoryProductCatalog`. `RemoteProductCatalog` implies a `/products` path, nothing more. No backend code is in the repository. | Everything on the server side: the wish list capabilities, ownership, and a way to name discontinued products. **Whether a backend catalog exists at all is an assumption.** |
| Persistence | None. `Cart` is a pure value type. | None is required on the device. See D6. |

**Consequence:** the Wish List cannot be built in isolation. It needs an authentication
capability, extensions to `Catalog` and `Networking`, and new dependency edges between modules.
Each edge is listed in section 7 for approval before any work.

### Prerequisites (blockers, not design choices)

These must be resolved, or explicitly scoped out, before any work is estimated.

- **T11.** No identity provider, sign-in or account creation exists, so Flow C cannot be built,
  and no authenticated request can be tested end to end.
- **T12.** No search or category pages exist, so WISH-5 can only be partly delivered.
- **OQ-2, OQ-4 and OQ-7** block parts of the backend and the availability model.

## 1. System boundaries

| Component | Responsibility |
|---|---|
| **Backend wish list capability** (assumed, not in the repository) | Source of truth. Offers the capabilities of section 4: ensure saved, ensure removed, read the ordered list with each product's current state. Derives the owner only from the authenticated identity. |
| **Backend catalog** (assumed) | Current price, availability, image and name. How it names a discontinued product (T6) is its own concern and invisible to the client. |
| **Identity provider** (unknown) | Sign-in, account creation and tokens. Neither the PRD nor the repository describes it. |
| **iOS `WishList` module** (new) | The wish list read model, the remote service, `WishListAccount` (its own session input, D3), and `WishListStore`: per-product saved state, entries, in-flight operations, load ordering, the pending guest save, and the session lifecycle. No UI. |
| **iOS `Account` module** (exists, nearly empty) | Owns the session, the "signed in / guest" state and the credentials, and resolves a token for a given account (D8). |
| **iOS `Networking`** (exists) | Transport, plus an `AccessTokenProvider` protocol and an authenticating `HTTPClient` decorator bound to one account (D8). Still depends on nothing. |
| **iOS `Catalog`** (exists) | Gains availability (available or out of stock) and an image. Price stays required. Never contains discontinued products. |
| **iOS `App` shell** (exists) | Presentation and wiring only: draws the toggles and the wish list screen, shows the sign-in sheet when the store asks for it, handles navigation, and forwards session changes to the store. |

**Reused as is:** `Money`, `Product.ID`, `PriceFormatter` (WISH-25 asks for "displayed the same
way as in listings", which means the same formatter), `Spacing`, and the "views in the App, logic
in the modules" split.

**Reused with extensions:** `Product` (availability, image), `HTTPRequest` (method, body),
`StubHTTPClient` (keyed on method and path, recording requests, answering in sequence, delaying
and reordering responses: see T3),
`Account` (session).

**Not reused:** `ShoppingCart`. The two features are independent by requirement (WISH-38), and
WISH-6 forbids a toggle in the cart.

## 2. Domain model

All public types are `Sendable`, as the project conventions require.

### Entities

- **Customer** (`Account`). Owns exactly one wish list. The wish list is implicit: it is never
  created or named (WISH-1).
- **WishList.** An ordered collection of `SavedProduct` belonging to the signed-in customer. On
  the client it has no id of its own and no customer id. It is always "my list".
- **SavedProduct** (`WishList`). `productID`, `savedAt`, and a `Summary`.
- **SavedProduct.Summary** (`WishList`). A read model for the wish list screen: `name`, `image`,
  `price: Money?` and `status: available | outOfStock | discontinued`. The price is absent exactly
  when the status is `discontinued` (WISH-34).
- **Product.Availability** (`Catalog`). `available | outOfStock`. A discontinued product is not a
  catalog product: the PRD defines it as "removed from the catalog".

**Relationships:** Customer 1 to 1 WishList, and WishList 1 to many SavedProduct. A SavedProduct
references a Product by id. The reference may point to a product that is no longer in the
catalog.

### D7. The wish list owns its own read model; `Product` keeps a required price

- **Approach:** `Catalog` gains `availability` (available, out of stock) and an image, and `price`
  stays required. `WishList` decodes its own `SavedProduct.Summary`, which is the only place where
  `discontinued` and an absent price exist.
- **Rationale:** a discontinued `Product` would need an optional price. `Cart.currencyCode`,
  `Cart.subtotal`, `Cart.add`, `CatalogView` and `ProductDetailView` all rely on a required price,
  so the change would spread into `ShoppingCart`, `Checkout` and the App. Keeping discontinued
  products out of `Catalog` also matches the PRD's definition, and no catalog consumer has to
  filter them.
- **Alternative:** add `discontinued` to `Product` and make `price` optional (revision 1, T2).
  Rejected for the reasons above.
- **Trade-off:** name, image and price appear in two types. They are read models for two
  different consumers, not a duplicated concept. An entry of the wish list is not a `Product`, so
  opening its detail page needs a lookup (T15).

### Invariants

| Invariant | Source |
|---|---|
| A product appears at most once, with no quantity and no variant. | WISH-11, WISH-12 |
| Order is `savedAt` descending, and the customer cannot change it. | WISH-23 |
| No size limit. | WISH-13 |
| An entry leaves the list only by an explicit removal from its owner. | WISH-37 |
| Saving never removes anything, and saving an already saved product leaves it saved. | WISH-14, WISH-17 |
| The price shown is always the current price, never a stored one. | WISH-25 |
| Only the owner can read or change the list. | WISH-2 |

### M1. The identity of an entry is `(customer, productID)`

- **Approach:** no separate entry id.
- **Rationale:** WISH-12 then holds by construction. The key also matches the toggle's question,
  "is product P saved?".
- **Alternative:** a surrogate entry id. It would allow duplicates unless a second constraint is
  added, and gives nothing in v1 because there are no variants or quantities.
- **Trade-off:** adding variants later would require a new key. That is acceptable, since
  variants are an explicit non-goal.
- **Link to OQ-3:** M1 does not decide what happens to `savedAt` when a removed product is saved
  again. That stays open (T9).

## 3. Architecture and responsibilities

### D1. A new `WishList` feature module

- **Approach:** add `Packages/WishList` with the read model, a `WishListService` protocol with a
  remote implementation, and `WishListStore`. Its dependencies are `Catalog` (for `Product.ID` and
  `Money`) and `Networking` (to receive an `HTTPClient`).
- **Rationale:** this follows ADR 0001 and the protocol-plus-remote pattern of `ProductCatalog`.
- **Point to approve (T1):** rule 5 of the overview says features "receive an `HTTPClient`",
  which implies `Networking`, but rule 3 does not list it and no feature declares it today. If the
  edge is approved, rule 3 of the overview should be fixed in the same change.
- **In-memory service:** only if the App's sample mode needs one, as it does for the catalog. An
  in-memory fake would reimplement backend semantics (ordering, idempotency). Tests exercise the
  remote service over the extended `StubHTTPClient` (T3), which also covers decoding.
- **Alternative:** put the remote client in `Catalog`. That mixes customer data into the catalog,
  so it is rejected.
- **No dependency on `Account`.** Features must not depend on each other. The store learns about
  the session only through `sessionDidChange(WishListAccount?)`, a type `WishList` declares
  itself (D3). Requests are authenticated by the per-account client of D8.

### D2. Views stay in the App, as presentation only

- **Approach:** the save toggle, the wish list screen and the entry row are SwiftUI views in
  `App/Sources`, built on `WishListStore`, as `CatalogView` is today. They hold no flow logic: the
  guest flow is modelled in the store (D9).
- **Alternative:** views inside the `WishList` module. That diverges from the current pattern and
  would make the toggle a cross-module view that catalog screens embed.
- **Trade-off:** with D9, the App only draws and navigates, so keeping views there costs nothing
  in testability. `Catalog` never learns about wish lists.

### D3. One store for the app's lifetime, driven by explicit session changes

- **Approach:**
  - `WishListStore` is `@MainActor @Observable`, which also makes it `Sendable`. The App creates
    one instance at launch.
  - **Session input.** Its only session input is `sessionDidChange(WishListAccount?)`, called only
    by the App. `WishListAccount` is declared by `WishList` itself: an opaque account identifier,
    with `nil` meaning a guest. The App maps `Account`'s session to it, so `WishList` never
    imports `Account`. The identifier is used only to detect a change of account. It is never
    sent to the server (section 5, Ownership).
  - **When the App calls it.** Only when the signed-in account changes: at launch once the stored
    session has been restored or found absent, at sign-in, at sign-out, and on a switch between
    accounts. **A token refresh is not a session change** and is never forwarded. A call with the
    same account as the previous one changes nothing.
  - **Undetermined session at launch.** Until the first call, the session is **undetermined**.
    Every product state is `unknown`, and `requestSave` neither sends a request nor asks for
    sign-in, so a signed-in customer is never asked to sign in again while the session is being
    restored. What the customer sees in this state belongs to T14.
  - **Session generation.** Each call that changes the account increments a session generation.
    Every request records the generation it was sent under, and a response from an older
    generation is dropped without touching the state. The same call discards the per-account
    client (D8) and cancels in-flight tasks; cancelling is an optimisation, the binding of D8 is
    what guarantees correctness.
  - `sessionDidChange(nil)` (sign-out) clears every per-product state and entry (WISH-8).
    `sessionDidChange(account)` starts a load of the list, after the pending save if there is one
    (D9).
- **Per-product state:** each product is `unknown`, `saved` or `notSaved`, plus an in-flight flag.
  `unknown` is distinct from `notSaved`: the store never claims a saved product is not saved
  (WISH-7).
  - Before the first **complete** successful load of the session, every product is `unknown`.
  - After a complete successful load, a product in the list is `saved` and a product missing from
    it is `notSaved`. This rule holds only if the list is read whole (T10).
  - If a later refresh fails, the store keeps the last confirmed states, which may be stale, and
    reports the load error (assumption: OQ-5 covers the wish list screen, not refreshes behind a
    listing).
  - A save or removal of a product whose state is `unknown` is rejected by the store until T14
    decides otherwise.
- **Load ordering (R1).** The session generation separates customers but does not order
  operations within one session. Two rules do:
  - **Loads are numbered.** A load response is applied only if no newer load has already been
    applied. An older load arriving last is dropped.
  - **Recent changes are protected.** Each product carries a mark of its last save or removal,
    set when the change is sent. A load response leaves a marked product's state and entry
    unchanged if the load was sent before or during that change. The mark is cleared once a load
    sent after the change completed has been applied.
- **One source of truth:** the per-product states are derived from the entries whenever a load is
  applied, subject to the two rules above. A confirmed removal updates the state and removes the
  entry at once, wherever it was started. So unsaving from a detail page opened from the wish list
  removes the entry from the list before the customer goes back. A confirmed save updates the
  state at once. How its entry appears in the list depends on T17 (R2):
  - (a) if "ensure saved" returns the resulting entry, the store inserts it at the top when the
    product was absent, and leaves the position of an already present product to the next load
    (T8, OQ-3);
  - (b) otherwise, the entries are marked stale and reloaded the next time the wish list screen
    appears, which it always does on appearing (WISH-40).
- **Rationale:** with the load-ordering rules, the session generation and the account-bound
  client of D8, AC-5, AC-15 and AC-27 hold by construction, not by timing. A response for the
  previous customer can never land in the store (WISH-8, and WISH-2 for display), a stale load can
  never undo a confirmed change (WISH-7, WISH-19), and a request can never be sent with another
  account's token (WISH-2 on the server).
- **Rejected alternatives for load ordering:** running loads and changes one at a time, which is
  simpler, but a slow load would delay the loading indicator of a save (WISH-20). A server-side
  version or ETag, which is the most robust but needs backend support: kept as a backend option.
- **Alternative:** a new store instance for each signed-in session. It also isolates customers,
  but the pending guest save (D9) has to cross the session change, so the App would have to carry
  it from one instance to the next. That puts flow logic back in the App. Rejected.
- **Trade-off:** one long-lived object with a generation counter, numbered loads and change marks
  is more state to reason about than throwaway instances, but every rule is local to the store and
  testable in the package (section 8).

No other abstractions are added: no repository layer on top of the service, no use-case objects,
no local database.

### D8. Authentication: a token provider protocol in `Networking`

- **Approach:** `Networking` declares an `AccessTokenProvider` protocol and an authenticating
  `HTTPClient` decorator that uses it. `Networking` still depends on nothing.
- **A token is bound to one account (R4).** A provider answers "the token for this account, if
  this account is still the signed-in one", never "whoever is signed in now". If the account is
  no longer signed in when the token is resolved, the provider fails and the request is never
  sent.
  - At each `sessionDidChange(account)`, the store receives a **per-account client**: the
    decorator bound to that account. All of the session's requests go through it. The next
    session change discards it.
  - Failure scenario this prevents: A taps save, the request is stamped but not yet sent, A signs
    out and B signs in, and the decorator then resolves "the current token" to B's. The save
    would land in B's server-side list, and the dropped response would hide it until B's next
    load. The session generation alone protects only what the store displays; the binding
    protects the server.
  - `Account` must therefore be able to resolve a token for a given account, not only "the
    current token". This is a constraint on the identity integration (T11, T13).
- **Who implements the provider:** either `Account` implements it, which needs a new
  `Account → Networking` edge (T13), or, if that edge is refused, the App writes a small adapter
  from `Account`'s session to the protocol, and neither module imports the other.
- **Rationale:** this choice shapes the dependency graph for every future authenticated feature,
  not just the Wish List. A protocol in the dependency-free module keeps the graph one-way.
- **Alternatives:** the decorator in `Networking` reading `Account` directly, which breaks rule 1
  (`Networking` depends on nothing). Or per-feature auth headers, which leak tokens into features.
  Both rejected.
- **Trade-off:** one more protocol in `Networking`. Feature modules never see a token.
- **Credentials are owned by `Account`.** Where it stores them is an assumption (section 6).

### D9. The guest flow is modelled in the store

- **Approach:**
  - `requestSave(P)` returns `.needsSignIn` when there is no session, and records P as the
    **pending save**. Nothing is sent (WISH-15).
  - The App reacts to `.needsSignIn` by presenting sign-in or account creation. That is the App's
    whole part, plus returning to the screen afterwards.
  - While the session is undetermined (D3), `requestSave` neither sends nor asks for sign-in.
  - When `sessionDidChange(account)` arrives with a pending save, the store takes the pending save
    atomically, sends "ensure saved" for P **first**, and loads the list only after it completes,
    whether it succeeded or failed. A load can therefore never overwrite P back to "not saved"
    (WISH-16, WISH-17). If it failed, the WISH-21 error is reported; a specific message is OQ-6.
  - If the customer cancels, the App calls `cancelPendingSave()` and the store drops the intent
    (WISH-18).
  - **Sign-in and cancel may arrive in either order** from the sign-in sheet. A cancel that arrives
    first drops the pending save, and the later sign-in only loads. A cancel that arrives after
    `sessionDidChange(account)` has taken the pending save does nothing.
  - The pending save is sent at most once.
- **Rationale:** the flow with the most edge cases (cancel, an existing save, failure after
  sign-in, OQ-6) is then tested with `swift test`, without a simulator, as ADR 0001 intends.
  AC-10 to AC-14 become package tests for the logic plus UI tests for the presentation only.
- **Alternative:** the App remembers the intent and orchestrates the flow (revision 1). The shell
  "owns no logic of its own", and the App target is outside the package, so this logic would be
  reachable only by UI tests. Rejected.
- **Assumption:** the pending save lives only in memory. If the app is killed during sign-in, the
  intent is lost.

## 4. Key interactions

### The capability contract

The client relies on three capabilities. **Endpoint names and payloads are illustrative**, since
no backend is in the repository.

| Capability | Guarantee the client relies on | Illustrative form |
|---|---|---|
| Ensure saved | Idempotent. After success, P is in the caller's list exactly once. Never removes anything. Whether it also returns the resulting entry is open (T17). | `PUT /me/wishlist/items/{productId}` |
| Ensure removed | Idempotent. After success, P is not in the caller's list. | `DELETE /me/wishlist/items/{productId}` |
| Read the list | The caller's entries, newest first, each with the current name, image, price or none, and status. | `GET /me/wishlist` |

The owner is always derived from the authenticated identity, never from a parameter. There is one
read capability until T5 decides whether listings need a cheaper one.

### D5. Send the intent, never "toggle"

- **Approach:** the client sends "ensure saved" or "ensure removed" according to the state it
  displays.
- **Rationale:** both operations are idempotent, so retries and double taps are harmless and
  WISH-17 holds automatically.
- **Alternative:** a server-side "toggle". It would invert the wrong way when the client's view is
  stale, for example after a change on another device. Rejected.
- **Trade-off:** if the displayed state is stale, the customer's action may be a no-op on the
  server. The next load corrects the display.

### Save, from the detail page or a listing (Flow A)

1. The App calls `requestSave(P)`. With no session, the guest flow (D9) applies. While the
   session is undetermined, or while P's state is `unknown`, nothing is sent (D3, T14).
2. P is marked in flight and given a change mark (D3), and the toggle shows the loading indicator
   (WISH-20).
3. "Ensure saved" is sent through the session's per-account client (D8), stamped with the current
   session generation.
4. If it succeeds, P becomes `saved` (WISH-19). Its entry appears as T17 decides (D3).
5. If it fails, P's state is unchanged and an error is shown (WISH-21).

### Remove (Flow B, toggle, and Flow E, wish list screen)

"Ensure removed", with the same in-flight, change mark, confirm-then-update and failure path. On
the wish list screen the entry stays visible with a loading indicator on its remove control and
disappears only after the removal is confirmed.

### Load (launch, sign-in, wish list screen, listings)

- Triggered by `sessionDidChange(account)` once the session is determined at launch or changes,
  and each time the wish list screen or a listing appears (WISH-40).
- Each load is numbered. A response is applied only if no newer load has been applied, and it
  leaves products with a pending change mark untouched (D3, load ordering).
- On success, entries and per-product states are replaced from the response, subject to that
  rule. After a complete load, a product missing from the list is `notSaved`.
- On the first failure of the session, products stay `unknown`, and the wish list screen cannot
  show its entries. On a later failure, the last confirmed states are kept and the error is
  reported. What the customer sees in both cases is **unspecified** (OQ-5, T14).

### Guest save (Flow C)

See D9: no request as a guest, sign-in presented by the App, then "ensure saved" before the load,
or nothing on cancel, with sign-in and cancel accepted in either order. If "ensure saved" fails
after sign-in, the WISH-21 error is shown and the load still runs. Whether a specific message is
needed is **OQ-6**.

### Sign-out and switching accounts

`sessionDidChange(nil)`: the generation changes, the per-account client is discarded, in-flight
tasks are cancelled, every state and entry is cleared, and every toggle shows "not saved"
(WISH-8). Responses still in flight are dropped when they arrive.

A direct switch from A to B is a single `sessionDidChange(B)`: the same clearing, then a load for
B. A request of A's that was not yet sent fails at token resolution and is never sent with B's
token (D8).

### Opening a detail page from the wish list

An entry is a `SavedProduct.Summary`, not a `Product`, and `ProductDetailView` takes a full
`Product`. The only lookup today is `ProductCatalog.product(id:)`, which fetches the whole
catalog. How the App obtains the `Product` is open (T15).

### Unavailable products across the boundary

- *Out of stock:* the entry's status is `outOfStock`, the row is marked, and selecting it opens
  the detail page (WISH-32, WISH-33).
- *Discontinued:* the entry's status is `discontinued` with no price, the row is greyed out, and
  selecting it shows "No longer available" without navigating (WISH-34, WISH-35). Removing it is
  a normal "ensure removed" (WISH-36).
- The client never decides availability. It renders what the server says, so the surfaces cannot
  disagree.

### Failures across the boundary

Transport failure or timeout, 5xx, and 4xx are all shown to the customer as WISH-21. Two cases
need decisions:

- *401 (session expired):* not covered by the PRD, and left open (T7). Until T7 is decided, a 401
  is reported as the WISH-21 error, with no automatic sign-out. This interim rule also needs human
  sign-off.
- *Ambiguous outcome* (timeout after the server committed): the UI shows a failure while the
  server actually saved. Idempotency makes the customer's retry correct, and the next load
  corrects the display. This is an accepted, documented inconsistency window.

## 5. Data and synchronization

**Guarantees required of the server:** at most one entry per `(customer, product)`, with a
`savedAt` that orders the list. Nothing about price is kept with the entry (WISH-25 and the
non-goals). How the server stores this is a backend decision. Whether `savedAt` is assigned by the
server and what happens on a re-save are linked to **OQ-3** (T8, T9).

### D6. No persistence on the device

- **Approach:** the client keeps the wish list in memory only.
- **Rationale:** guests have no list (a non-goal), the server is the source of truth (WISH-39),
  and confirm-before-display (WISH-19) means there is nothing optimistic to queue.
- **Alternative:** an offline cache with queued writes. That contradicts WISH-19 and creates
  merge problems.
- **Trade-off:** the wish list is unusable offline. That is consistent with the PRD, but OQ-5
  should confirm it.

### D4. Displaying discontinued products

WISH-34 shows a greyed-out entry, which presumably keeps its name and image, but a discontinued
product "has been removed from the catalog". With D7, the client only decodes a `Summary` whose
status may be `discontinued`. Where the server finds the name and image is a backend decision
that the client cannot see (T6):

| Option | Pros | Cons |
|---|---|---|
| A. The backend catalog keeps discontinued products as tombstones (id, name, image, status). | One source of truth, no copied data. | Needs a backend catalog change. |
| B. The wish list keeps a snapshot of name and image when the product is saved. | Independent of the catalog. | The name and image can go stale. It must never include price (WISH-25). |
| C. The client joins saved ids with `ProductCatalog`. | Reuses existing code. | Rejected: discontinued products cannot be resolved, because they are not in the catalog. |

### Ownership

The owner is derived **only from the authenticated identity**. The client never sends a customer
id.

### Cross-device consistency

Reads happen when the wish list screen or a listing loads. There is no push or real time
(WISH-40, non-goal). Concurrent writes from two devices on the same product are both idempotent,
so the last write wins, which is acceptable.

### Success measure (WISH-41)

WISH-41 only asks that the measure "can be known". Who computes it (the wish list backend, an
analytics pipeline, or a reporting query) is open (T16), together with **OQ-8**.

### Requirements vs. assumptions

| Confirmed by the PRD | Technical assumption made here |
|---|---|
| The list is the same on every device (WISH-39). | A backend offers the three capabilities of section 4. Endpoint names are illustrative. |
| A change is visible on the next load, with no real time (WISH-40). | The list is reloaded when the wish list screen or a listing appears (strategy open: T5). |
| Confirm before display, loading indicator, error keeps the previous state (WISH-19 to WISH-21). | No automatic retry. |
| Newest first, by save time (WISH-23). | `savedAt` is assigned by the server, not the client clock (linked to OQ-3). |
| The current price is shown (WISH-25). | The server returns the current price in each entry. |
| Guests have no list (WISH-3). | The pending guest save is kept in memory only. |
| Every toggle shows "not saved" after sign-out (WISH-8). | Responses from an older session generation are dropped. |
| A toggle shows "saved" when the product is in the wish list (WISH-7), and a change is shown only once confirmed (WISH-19). | Loads are numbered and the newest applied wins. A load leaves products with a pending change mark untouched (D3). |
| A wish list is changed only by its owner (WISH-2). | A token is resolved for the account that started the request, never for whoever is signed in now (D8). |
| — | `WishList` receives the session as its own `WishListAccount`, and only on a change of account. A token refresh is not a session change (D3). |
| — | The session is undetermined at launch until the App reports it (D3, presentation open: T14). |
| — | A product's state can be `unknown` when the list could not be loaded (presentation open: T14). |
| — | A failed refresh keeps the last confirmed states (OQ-5 covers only the wish list screen). |
| — | After a complete load, a product missing from the list is not saved. This requires reading the list whole (T10). |
| — | A 401 is reported as the WISH-21 error until T7 is decided. |
| — | The server checks that a saved product id exists (linked to OQ-7). |
| — | Credentials are stored in the Keychain. |

## 6. Security and reliability

- **Account isolation (WISH-2):** every capability is scoped by the authenticated identity. None
  accepts a customer id. On the device, the session generation rule (D3) keeps one customer's
  responses out of the next customer's display, and the account-bound token (D8) keeps one
  customer's requests out of the next customer's list on the server.
- **Authorization:** all wish list capabilities require authentication. A guest never calls them
  (D9). The server enforces it anyway.
- **Duplicate prevention (WISH-12):** guaranteed by the contract ("at most one entry per customer
  and product") and by idempotent "ensure saved". A double tap is also blocked on the client by
  the in-flight flag (WISH-20).
- **Input validation (assumption):** the server checks that a saved product id exists. Whether
  saving a discontinued product is rejected depends on **OQ-7**.
- **Token handling:** tokens are owned by `Account` and reach requests only through the
  `AccessTokenProvider`, resolved for the account that started the request (D8). Feature modules
  never see them. Keychain storage is an assumption.
- **Privacy:** a wish list is personal data. Account deletion and retention are **OQ-2**, and they
  block the backend design of the deletion path.
- **Abuse:** with no size limit (WISH-13), a server-side rate limit on writes is a reasonable
  technical safeguard. It must not turn into a product limit.
- **Reliability:** operations are idempotent, so retrying is always safe. No silent retries, so
  feedback is honest (WISH-21). If a screen is left mid-request, the request still completes on
  the server and the store applies the result if the session generation has not changed. A
  confirmed change is never undone by an older load (D3).

## 7. Technical decisions and open questions

### Need approval (dependency edges and cross-module changes)

| # | Decision | Recommendation | Alternative | Approver |
|---|---|---|---|---|
| T1 | `WishList → Networking` dependency | Approve, and fix rule 3 of the overview in the same change so it matches `Package.swift`. | Inject a closure-based service from the App to avoid the edge, at the cost of more wiring. | Human (architecture) |
| T2 | Extend `Product` with availability (available, out of stock) and an image | Add them to `Catalog`. `price` stays required, and discontinued products stay out of `Catalog` (D7). | Add `discontinued` and an optional price to `Product`. Rejected: it spreads into `ShoppingCart`, `Checkout` and the App. | Human (architecture) |
| T3 | Extend `HTTPRequest` with method and body, and `StubHTTPClient` with it | Key the stub on method and path, let it record requests, answer a sequence of responses, and **delay and reorder** responses, so the races of section 8 can be expressed. This touches `NetworkingTests`. | Keep the stub as is. Rejected: a PUT and a DELETE to the same path become indistinguishable, and neither save-then-load scenarios (AC-3, AC-27) nor races can be expressed. | Human (architecture) |
| T4 | Where the session lives | `Account` owns the session. The App maps it to `WishListAccount` and forwards changes of account to `WishListStore.sessionDidChange` (D3). | `WishList → Account`, a forbidden feature-to-feature edge. | Human (architecture) |
| T13 | Who implements `AccessTokenProvider` (D8), and its shape | A provider that resolves a token **for a given account** and fails if that account is no longer signed in (D8). Implemented by `Account`, which needs a new `Account → Networking` edge. Decided together with T11. | An adapter in the App, with no new edge. Same per-account shape either way. | Human (architecture), with T11 |
| T18 | Store consistency rules (D3): `WishListAccount` and "notify only on a change of account", the undetermined session, numbered loads and change marks, complete-load semantics, keeping the last confirmed state on a failed refresh | Approve as written in D3. | Run loads and changes one at a time, or a server-side version or ETag (backend). | Architecture review |

### Cannot be decided from the PRD or the repository

| # | Question | Why it matters | Approver | Blocks |
|---|---|---|---|---|
| T5 | How listings learn the saved state cheaply: reload the full list on each listing load, cache it with a refresh when the app returns to the foreground, add a dedicated read of saved ids, or embed `isSaved` in catalog responses for signed-in users? | Reloading is simplest and literally matches WISH-40, but with no size limit (WISH-13) it grows with the list. Embedding is cheapest but couples the catalog API to customers. A provisional "reload the full list" would itself be a human decision, not a default. | Human, backend | Listings, not the store |
| T6 | Discontinued display data on the server: tombstones (D4-A) or a snapshot (D4-B)? | A backend decision only. The client is unaffected (D7). | Backend | Nothing on the client |
| T7 | Session expiry during a save or removal (401) | The PRD covers only guests. Reusing the guest flow is plausible, but it is a product decision. The interim rule (a 401 is the WISH-21 error, no automatic sign-out) also needs sign-off. | Product; human for the interim rule | Nothing, once the interim rule is accepted |
| T8 | Does re-saving an already saved product keep or refresh `savedAt`? | Not specified. Linked to OQ-3. Matters to the client only if T17 (a) is chosen. | Product, backend | Entry position after a save, with T17 (a) |
| T9 | Does a removed product saved again move to the top? M1, a hard delete and a server-assigned `savedAt` together would answer **OQ-3** with "yes". | The implementation must not settle OQ-3 silently: confirm it first. | Product | Backend behavior |
| T10 | Pagination of the list read, and of any saved-id read chosen in T5 | No size limit, and OQ-9 leaves presentation to design. **Not independent of D3:** if the read is paginated, a product missing from the first page no longer means "not saved", and the complete-load rule breaks. Either pagination is ruled out for v1, or D3 needs another source of saved state (tied to T5). | Backend, human | D3 semantics |
| T11 | Identity provider, sign-in UI and account creation | Missing entirely. Every wish list capability requires authentication, so nothing beyond the store over a stub can be tested end to end until it exists. It also defines how a token is resolved per account (D8, T13). | Human | Flow C, every authenticated request |
| T12 | Search and category pages | WISH-5 needs toggles there, but neither exists. | Product, human | Part of WISH-5 |
| T14 | How a toggle looks and behaves in the `unknown` state and while the session is undetermined at launch, and what the wish list screen shows when the load fails | Not covered by the PRD (OQ-5). The design only guarantees it never shows "not saved" for a saved product, and the store rejects changes in these states until T14 decides. | Product, design | The toggle's UI, not the store |
| T15 | How the App gets a `Product` to open the detail page from a wish list entry | `ProductDetailView` takes a full `Product`, and `product(id:)` fetches the whole catalog. Options: a single-product lookup in `ProductCatalog` (a `Catalog` change), or a detail view that loads by id. | Human (a `Catalog` or App change) | Opening a detail page from the wish list (WISH-28, WISH-33, AC-21, AC-23) |
| T16 | Who computes the success measure (WISH-41) | WISH-41 only asks that it can be known. Linked to OQ-8. | Product, backend | Nothing on the client |
| T17 | How a confirmed save adds its entry to the list (D3, R2): (a) "ensure saved" returns the resulting entry, or (b) the entries are marked stale and reloaded when the wish list screen next appears | The contract of revision 2 did not say that "ensure saved" returns the entry's name, image, price and status, so the store could not add a displayable entry. (b) needs no contract change and still satisfies WISH-40 and AC-3. | Backend for (a); architecture review for (b) | The store's save path |

### Blocking implementation planning

- **Approvals:** T1, T2, T3 (with delayed and reordered responses), T4, T13 (with the per-account
  token) and T18.
- **Decisions:** T17, and T10 settled against D3.
- **Prerequisite:** T11, acknowledged as a prerequisite rather than a planning task.
- **Blocking parts only:** T14 blocks the toggle's UI, T15 blocks opening a detail page from the
  wish list, T5 and T12 block listings.

### PRD open questions with a technical impact

- **OQ-1:** if the answer depends on the customer's country or currency, the server will need
  that context, and nothing sends it today.
- **OQ-2:** the deletion path on account deletion.
- **OQ-3:** the `savedAt` rule on re-save (T8, T9).
- **OQ-4:** how availability is computed for a product with variants, which do not yet exist in
  `Product`.
- **OQ-5:** the load-failure screen (T14).
- **OQ-6:** the message when the save after sign-in fails.
- **OQ-7:** whether saving a discontinued product is rejected.
- **OQ-8:** the measurement period (T16).

### Missing from the repository

- An authentication and session design.
- A backend or API contract (only `/products` is implied).
- A product image and availability model, and variant data.
- A single-product lookup in `Catalog`.
- Search and category features.
- An Account UI.
- Documented error-handling or retry conventions.

## 8. Scenarios the package tests must cover

These run with `swift test`, without a simulator, over the extended `StubHTTPClient` of T3, which
must be able to delay and reorder responses. Presentation (loading indicators, the sign-in sheet,
navigation) stays in App UI tests. This list states what the design must be shown to guarantee; it
is not an implementation plan.

1. Launch with a stored session: undetermined → load → states derived from the list. Launch as a
   guest: every state is "not saved".
2. A save, and a removal, each confirmed while a load is in flight: the older load does not
   overwrite them (D3, load ordering).
3. Two overlapping loads answering out of order: the newer one wins.
4. Sign-out while a save, a removal or a load is in flight: the late response changes nothing,
   and every product shows "not saved" (WISH-8).
5. Switching from A to B while A's save is not yet sent: it is never sent with B's token (D8).
   Asserted on the requests the stub records.
6. A token refresh for the same account does not clear the store (D3).
7. Guest save: needs sign-in → sign-in → "ensure saved" sent **before** the load → saved (AC-11,
   AC-12).
8. Guest save of a product already in the account: it stays saved (AC-13).
9. Guest cancels: nothing is sent (AC-14). Sign-in and cancel arriving in both orders (D9).
10. The pending save fails after sign-in: the error is reported and the load still runs (OQ-6 left
    open).
11. A failed save and a failed removal: the previous state is kept and the error is reported
    (AC-17).
12. A failed first load leaves states `unknown`. A failed refresh keeps the last confirmed states.
13. Double tap: one request only, because the product is in flight (WISH-20, WISH-12).
14. A removal confirmed from a detail page updates the wish list entries (AC-18).

## Revision history

### Revision 3: answers to the consistency review

| Finding | Severity | Change |
|---|---|---|
| R1. A list load could overwrite a newer confirmed change in the same session | High | D3: numbered loads (newest applied wins) and per-product change marks that a load leaves untouched. Flow A, Remove and Load updated. Approval: T18. |
| R2. A confirmed save had no entry data to add | Medium | D3 and the contract: the two options recorded as new T17, not chosen. |
| R3. `Session` undefined, implying `WishList → Account`; token refresh mistaken for a session change | Medium | D1, D3: `WishListAccount` declared by `WishList`, the App calls only on a change of account, a token refresh is never forwarded. T4 updated. |
| R4. A request could be sent with another account's token | High | D8: a provider resolves a token for a given account and fails if it is no longer signed in, through a per-account client discarded on each session change. Sign-out and switching updated, section 6 updated, T13 widened. |
| R5. Lifecycle transitions unspecified | Medium | D3: undetermined session at launch, complete-load semantics, failed refresh keeps the last confirmed state, changes rejected in `unknown`. D9: sign-in and cancel in either order, load after the pending save whatever its outcome. T14 widened. New section 8 lists the package test scenarios. |
| R6. Other decisions blocking implementation | Medium | Section 7: T10 tied to D3, T11 blocks every authenticated request, T3 and T13 widened, T17 added, an approver and a "blocks" column added, and a "Blocking implementation planning" list. T7 gets an interim rule that needs sign-off. |
| R7. New rules not recorded as assumptions | Low | Section 5 assumptions table extended. D3's rationale now names the rules it depends on. |

### Revision 2: answers to the design review

### Revision 2: answers to the design review

| Finding | Change |
|---|---|
| F1. Store lifecycle and sign-out races | D3 rewritten: one `@MainActor @Observable` store, `sessionDidChange` as its only session input (including at launch), a session generation that drops stale responses, `unknown` state on load failure. Flow C sends "ensure saved" before the load (D9). |
| F2. Location of the auth decorator | New D8: `AccessTokenProvider` and the decorator in `Networking`, implemented by `Account` (new edge T13) or by an App adapter. |
| F3. Discontinued state on `Product` | New D7: `Product` keeps a required price and gains only available or out of stock. `WishList` owns `SavedProduct.Summary`, the only type with `discontinued`. T2 and D4 updated. |
| F4. Guest flow in the App | New D9: `requestSave`, `.needsSignIn`, the pending save and `cancelPendingSave` live in the store. The App only presents and navigates. D2 updated. |
| F5. API contract presented as decided | Section 4 is now a capability contract with illustrative endpoints. The saved-id endpoint is removed until T5. Section 5 states guarantees, not a schema. WISH-41's owner is open (T16). |
| F6. `StubHTTPClient` not reusable as is | Moved to "reused with extensions" and included in T3, noting the impact on `NetworkingTests`. |
| F7. Gaps in the in-memory sync | D3: per-product `unknown`, `saved`, `notSaved`, derived from the entries and updated together on every confirmed change. New T15 for the detail-page lookup. T5 and T10 cover the cost of reading ids. |
| F8. Assumptions read as decisions | OQ-1 bullet reworded. Input validation, Keychain storage and `savedAt` moved to assumptions. M1 and section 5 linked to OQ-3. T8 no longer states a preference. |
| Section B notes | T1 includes the overview fix. The in-memory service is kept only for sample mode. D4-C's reason is the unresolvable discontinued product. Section 5 states a contract guarantee. |
| Section C | Prerequisites listed explicitly in section 0. |
