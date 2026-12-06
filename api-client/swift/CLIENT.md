# Swift library and CLI

This package implements the captured login, membership credits, schedule, class details, existing-client ten-class purchase, booking, and guarded early reservation cancellation workflows. It uses Foundation and Security with no external package dependencies. The CLI runs on macOS 13 or later; building requires Swift 6 or later.

The implementation is based on the November 21, 2026 captures. Offline tests use captured, redacted response shapes and synthetic credentials and plan IDs. CLI configuration tests use temporary directories and profiles; they make no Keychain changes or network calls. On November 21, 2026, the CLI successfully completed live email/password login, Keychain session persistence, remaining-credit queries, three days of schedule queries, and class-detail queries. No purchase or booking was made during that initial validation. On December 6, 2026, the rebuilt release CLI also completed one authorized early cancellation after 35 offline test functions passed: the selected reservation disappeared, another confirmed reservation remained, and one pass credit was restored. See the [separate protocol verification report](../../protocol/CANCELLATION.md#authorized-live-verification--december-6-2026) for evidence and limits.

## Build and test

From the Swift package directory (`api-client/swift`):

```sh
swift build
swift test
.build/debug/pushpress help
```

Use `.build/debug/pushpress` for the commands below, or build an optimized executable with `swift build -c release` and use `.build/release/pushpress`. Keep the generated `PushPress_PushPress.bundle` resource bundle beside a copied executable: it contains the GraphQL documents. Running from the build directory needs no installation.

For the restricted Codex environment used during development, caches and build products were directed to temporary directories:

```sh
CLANG_MODULE_CACHE_PATH=/tmp/pushpress-clang-cache \
SWIFTPM_MODULECACHE_OVERRIDE=/tmp/pushpress-swift-cache \
swift test --disable-sandbox --scratch-path /tmp/pushpress-swift-build
```

## CLI workflow

### Log in

```sh
.build/debug/pushpress login --gym strongfriends --email 'you@example.com'
```

The password prompt disables echo. `--password-stdin` reads one line from stdin; `PUSHPRESS_PASSWORD` is also supported. There is deliberately no password argument that would put it in shell history. The username is the account's email address, as observed in the login protocol.

Login downloads the gym's public purchase-page bootstrap, uses its public bearer token for the `Login` mutation, then uses the returned member token to obtain the global user ID. It does not need a previously captured member token. Access and refresh tokens are stored in macOS Keychain under service `PushPressCLI.session.v1`. Passwords are not persisted. Tokens are not included in CLI output. macOS may request permission to access the Keychain item, especially after rebuilding or moving the executable.

Every command supports `--profile NAME` to keep accounts separate. The default is `default`. `logout` deletes that profile's local session; server-side revocation is not implemented. The refresh exchange was not captured, so an expired or rejected session requires another login.

### Remaining credits

```sh
.build/debug/pushpress credits
.build/debug/pushpress credits --all --json
```

Each pass is shown separately, with its subscription ID, status, term, and server-provided `currentPeriodUsage.available`. An active pass can have zero remaining credits. Completed passes are included only with `--all`. JSON output includes usage details such as check-ins, late cancellations, reservations, and no-shows. Credits are not summed across plans with potentially different eligibility rules.

### Save a local plan label, inspect a plan, and buy a ten-class pass

Register a plan ID supplied by you or the gym under a label. Replace `PLAN_ID` and `LABEL` with your own values:

```sh
.build/debug/pushpress plan-save --gym strongfriends --profile live-test \
  --label LABEL --plan PLAN_ID
```

`plan-save` only writes local configuration. It does not log in, read Keychain, query plan availability, or make a payment. Labels are case-sensitive and scoped to both the gym host and `--profile`; the default profile is `default`. Saving the same label for the same gym/profile replaces its ID. The same label in other gyms or profiles is unaffected. Gym subdomains and equivalent HTTPS origins use the same scope. A saved label is only a reference, not evidence of eligibility or authorization to purchase.

Configuration is stored outside the checkout at `~/Library/Application Support/PushPressCLI/plans.json`, with owner-only file permissions. For isolated configurations or tests, set `PUSHPRESS_CONFIG_DIR` to an absolute directory outside any Git checkout; `plans.json` will be stored there. Registration writes atomically under a local file lock. Invalid or unsupported configuration is reported without overwriting it. This file contains plan references, not session tokens. Do not commit your local configuration. No labels are installed by default.

Use the same profile used when saving the label and logging in:

```sh
.build/debug/pushpress plan --profile live-test --plan-label LABEL --json
.build/debug/pushpress billing --profile live-test
.build/debug/pushpress purchase-10 --profile live-test --plan-label LABEL --billing BILLING_ID
```

Both `plan` and `purchase-10` require exactly one of `--plan-label LABEL` or `--plan PLAN_ID`. There is no built-in gym, account, or offer fallback. Unknown labels produce an error for the current session's gym and profile; there is no cross-gym or cross-profile fallback. An explicit raw ID remains useful for a one-off plan selection. The former library constant for a gym-specific offer has been removed; library callers must supply their own plan ID.

Plan IDs and labels do not bypass server eligibility rules. The CLI uses the existing plan and invoice checks for the explicit selection and never discovers or substitutes other offers. The client always fetches the current plan and invoice preview instead of assuming a price. If a plan has multiple prices, also supply `--price PRICE_ID`. It requires an active ten-session pack, a nonrecurring price, and an active saved billing method belonging to the current user. It does not add new payment cards or implement payment challenges.

The command above only previews the purchase. After inspecting its total, replace `AUTHORIZED_AMOUNT` below with the maximum amount you authorize:

```sh
.build/debug/pushpress purchase-10 --profile live-test --plan-label LABEL --billing BILLING_ID \
  --confirm --max-total AUTHORIZED_AMOUNT --currency USD
```

Amounts are in major currency units. The library uses `Decimal`. A quote lasts five minutes and is bound to the client instance and login session. Immediately before submitting a purchase, the client fetches another invoice preview and rejects changes in total or currency. The server's purchase request has no observed maximum-total or quote-lock field, so this local check cannot guarantee against a server-side price change after the preview.

An existing pass may cause a `SubscriptionPurchaseRequiresDuplicateConfirm` response. The CLI reports this and exits with status 3. It does not automatically acknowledge it. If you intend to own another pass, rerun with the explicit flag:

```sh
.build/debug/pushpress purchase-10 --profile live-test --plan-label LABEL --billing BILLING_ID \
  --confirm --max-total AUTHORIZED_AMOUNT --currency USD --acknowledge-duplicate
.build/debug/pushpress credits --profile live-test
```

The CLI fetches a fresh quote on each invocation. A successful purchase prints the new subscription ID; use it when booking. Do not rerun a purchase just because the client reports an unknown outcome. First check memberships with `credits`.

### Check capacity and book

```sh
.build/debug/pushpress classes --date 2026-11-23 --title StrongFit
.build/debug/pushpress class --id CLASS_ID
.build/debug/pushpress book --class CLASS_ID --subscription SUBSCRIPTION_ID
```

Choose the class ID from the schedule and a subscription ID from `credits`. Class details show `spotsAvailable`, `attendanceCap`, and their difference, called unavailable slots. That difference is not asserted to be a count of unique attendees. The schedule is paginated automatically.

The last command previews the class and pass. To create the reservation:

```sh
.build/debug/pushpress book --class CLASS_ID --subscription SUBSCRIPTION_ID --confirm
.build/debug/pushpress reservations
.build/debug/pushpress credits
```

Before booking, the library reloads class capacity and subscriptions, and checks that the chosen pass belongs to the user, is active, and has available credits. The server still decides registration-window, plan-eligibility, and capacity rules. A spot can disappear between reading availability and booking. HTTP 200 with GraphQL `errors` is treated as a failure, including the captured “out of sessions” response.

Schedule and class-detail output retains raw class times as strings. Cancellation alone interprets the documented wall-time format using the authenticated gym timezone. Captured timestamps with a `Z` suffix corresponded to gym-local wall times; treating those strings as ordinary UTC dates would shift the displayed class. The CLI labels them as raw times and does not perform timezone conversion.

During live validation, the schedule and class-detail availability counts agreed for three upcoming classes. They differed for one class that had already ended: the schedule reported four available places out of six, while class details reported six. The cause is unresolved. Do not use past-class availability to infer historical attendance.

### Cancel an exact reservation

```sh
.build/release/pushpress reservations --profile live-test
.build/release/pushpress cancel --profile live-test --reservation RESERVATION_ID --class CLASS_ID
# Only after reviewing the preview and authorizing this exact cancellation:
.build/release/pushpress cancel --profile live-test --reservation RESERVATION_ID --class CLASS_ID --confirm
.build/release/pushpress credits --profile live-test
```

Both IDs are required; the CLI never selects by title, ordinal, or nearest time. Without `--confirm`, it only reads. The library verifies the exact reservation belongs to the current member and gym, matches the class occurrence, and is active, confirmed, not waitlisted, and not cancelled. It fetches the current class policy and authenticated gym timezone. Supported Core `...:ss.000Z` values are gym wall times, not UTC instants. Preview dates are encoded as actual UTC instants with the gym timezone alongside them.

Only early cancellation is supported. Unknown timezone/format, ambiguous DST times, positive or beyond-seven-day offsets, missing state, and the late window (including a 30-second safety margin) are rejected. There is no late-cancel override. This checks the documented late-cancellation policy; the server remains authoritative and the mutation has no atomic policy/fee guard. If separate terms indicate a penalty, do not confirm.

`--confirm` re-fetches and validates all checks immediately before the one mutation. A matching UUID acknowledgment and an independent upcoming-reservations read showing the reservation cancelled or absent are both required for success. A failed readback or uncertain write reports an unknown outcome; reconcile by reading and never blindly repeat. Each library client permits at most one cancellation attempt per reservation, including uncertain outcomes. This does not coordinate different processes.

The authenticated member mutation is evidenced by the deployed vendor web app, separately from the original traffic capture; see [CANCELLATION.md](../../protocol/CANCELLATION.md) for provenance and limits. This cancels class reservations, not subscriptions or memberships.

### Automation and errors

All commands accept `--json`; successful data goes to stdout and errors go to stderr as `{"error":"..."}`. Exit codes are 0 for success or a preview, 1 for an error, and 3 for duplicate-plan confirmation required. `--help` works on each command.

There are no application-level automatic retries of bookings, purchases, or cancellations. A network failure, HTTP 5xx, or undecodable write response produces `mutationOutcomeUnknown`. A purchase quote is consumed even in that case. Reconcile with `credits` or `reservations` before deciding to attempt another write. These reads help reconcile outcomes; they do not provide an idempotency guarantee. No idempotency key was captured. Refunds and membership cancellation remain unsupported.

## Library usage

Add this folder as a local Swift package in Xcode and select the `PushPress` product, or add a local dependency in another package:

```swift
dependencies: [
    .package(path: "/absolute/path/to/pushpress-protocol/api-client/swift"),
],
targets: [
    .executableTarget(
        name: "YourApp",
        dependencies: [.product(name: "PushPress", package: "swift")]
    ),
]
```

The following runs inside an async function; replace credentials and identifiers (including `chosenPlanID`) with your own values:

```swift
import Foundation
import PushPress

let client = try PushPressClient(
    gymURL: URL(string: "https://strongfriends.pushpress.com")!
)
let session = try await client.login(email: email, password: password)
let passes = try await client.subscriptions()
let classes = try await client.classes(on: "2026-11-23")
let details = try await client.classDetails(id: chosenClassID)

let quote = try await client.prepareTenClassPassPurchase(
    planID: chosenPlanID,
    billingID: chosenBillingID
)
```

Present `quote.invoice.total`, `quote.invoice.currency`, the plan, and the billing method to your user. After the caller has authorized the purchase:

```swift
let outcome = try await client.purchase(
    quote,
    authorization: PurchaseAuthorization(
        maximumTotal: authorizedMaximum,
        currency: authorizedCurrency
    )
)
switch outcome {
case .purchased(let subscription):
    print(subscription.uuid)
case .requiresDuplicateConfirmation(let duplicate):
    print(duplicate.message)
}
```

If the user explicitly approves buying a duplicate, call `purchase` again on the same unexpired quote with `acknowledgeDuplicatePlan: true`. A successful or uncertain purchase consumes the quote. A duplicate-confirmation response permits reuse of the quote. Do not implement a generic retry loop around these methods.

Once a pass and class have been selected and booking has been authorized:

```swift
let reservation = try await client.book(
    classID: chosenClassID,
    subscriptionID: chosenSubscriptionID
)
let reservations = try await client.upcomingReservations()
```

The library is an actor. Its read and write methods use `async throws`. Unlike the CLI, calling a library write method directly performs the write; there is no interactive prompt. It prevents simultaneous bookings for the same class within one client instance and prevents concurrent reuse of a purchase quote. Those guards do not coordinate separate processes or client instances.

`Session` is `Codable` and contains credentials. Library callers are responsible for secure persistence; avoid logging or writing it to source control. Restore it using `PushPressClient(gymURL:session:)`. `authenticatedSession()` returns the current session, and `clearSession()` forgets it in memory. A known JWT expiration is checked locally; tokens remain subject to server validation and revocation. Only HTTPS gym origins under `pushpress.com` are accepted. The default transport refuses cross-origin redirects and redirects of POST requests.

| Method | Result |
|---|---|
| `login(email:password:)` | Authenticated `Session` |
| `subscriptions()` | All returned subscriptions and their individual usage |
| `classes(on:)` | Schedule for a `YYYY-MM-DD` date, across returned pages |
| `classDetails(id:)` | Capacity, available spots, raw times, registration offsets |
| `upcomingReservations()` | Upcoming reservations for inspection/reconciliation |
| `billingMethods()` | Saved billing methods, across returned pages |
| `plan(id:)` | Current active plan from its direct purchase link |
| `prepareTenClassPassPurchase(planID:billingID:priceID:)` | Noncharging `PurchaseQuote` |
| `purchase(_:authorization:)` | Purchased subscription or duplicate-confirmation result |
| `book(classID:subscriptionID:)` | Created reservation |
| `prepareCancellation(reservationID:classID:)` | Read-only validated early-cancellation preview |
| `cancelReservation(reservationID:classID:)` | One cancellation, followed by independent reservation reconciliation |

`HTTPTransport` is injectable for tests or an application-specific network layer. The bundled transport uses an ephemeral `URLSession`, avoids cookie persistence, and sets request/resource timeouts. Tests use an in-memory transport exclusively and make no network calls or Keychain changes.

## Scope

This client covers the workflows above. It does not implement Workouts, token refresh, password reset, new-card entry, 3-D Secure, late cancellation, membership cancellation, refunds, or waitlisting. The broader captured protocol remains documented in [PROTOCOL.md](../../protocol/PROTOCOL.md). Response types intentionally retain fields needed for this client; the JSON schemas and redacted examples describe additional observed fields.

Test fixtures originate from selected files in the project’s `../../protocol/examples/` directory, with bootstrap HTML reconstructed around the captured `__NEXT_DATA__` object and synthetic login tokens. The tests also construct changed totals, pagination, transport failures, and malformed responses to exercise cases beyond the successful capture.

Cancellation tests use synthetic reservations and credentials, an in-memory transport, timezone/cutoff boundaries, unsafe selections, server rejections, uncertain responses and independent reconciliation. They never access Keychain or make network requests.
