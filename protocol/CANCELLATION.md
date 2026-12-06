# Authenticated member reservation cancellation

## Evidence and provenance

Inspected December 6, 2026, separately from the November 21 traffic capture. No write endpoint was probed to discover this contract.

- Vendor entry point: https://members.pushpress.com/
- Public deployed Flutter asset: https://members.pushpress.com/main.dart.js
- Inspected asset size: 6,328,156 bytes; SHA-256 `666133e48e333a6336fe0ee839ddc99fec3bb3fbdf3f7bc9e83954837cd20353`.
- Official member instructions describe selecting a reservation and cancelling it: https://help.pushpress.com/en/articles/4502509-member-app-check-in
- Official calendar settings explain the late-cancellation window and session deduction for punch-card/limited plans: https://help.pushpress.com/en/articles/508484-how-to-create-a-class-in-the-core-calendar

The public asset was read as source, not executed or modified. No member credentials, production IDs, or payment details are included here. Minified symbol names below apply to this exact asset only.

## Reconstructed GraphQL document

The deployed app's AST declarations define operation `CancelReservation` (`B.b_p`), mutation type (`B.b1`), required String variable `reservationId` (`B.Rq`, `B.S6`, `B.Jh`, `B.aN`, `B.IJ`), root field `cancelReservation` (`B.b13`), argument `cancelReservationInput` (`B.b12`), and input field bound to that variable (`B.JE`, `B.JT`, `B.TA`). The selection `B.hb` / `B.aTA` contains `uuid` (`B.bN` / `B.mY`) and `__typename` (`B.w`). Document `B.a4l` is used by mutation-options builder `cyR` and mutation helper `aUF`.

```graphql
mutation CancelReservation($reservationId: String!) {
  cancelReservation(cancelReservationInput: {reservationId: $reservationId}) {
    uuid
    __typename
  }
  __typename
}
```

The actual member UI handler `bbi` calls that mutation with `reservationId` from the selected reservation, checks GraphQL errors, refreshes reservation data, and shows success or failure. Generated decoder `cLk` reads `data.cancelReservation.uuid`. The identifier is the reservation UUID, not the class/calendar UUID. The existing authenticated member GraphQL transport posts the document and variables to `https://api.pushpress.com/v2/graph/graphql` with the member bearer token.

This is distinct from read-only `/v2/subscription/subscription-cancel-requests`, which concerns membership cancellation requests and establishes no class-cancellation contract.

## Time and penalty checks

Vendor function `W1` compares the current instant with class start plus its late-cancel offset in minutes. Its `e6` date conversion takes the calendar components and constructs them in the gym's configured timezone. This independently corroborates the Core wall-time behavior described in PROTOCOL.md: a raw `Z` suffix does not make these class times actual UTC instants. The member UI displays a warning in the late window about a possible fee or lost session credit.

The Swift implementation gets the current authenticated gym timezone from the already-captured `GET /v2/client/client/{clientUuid}` response and verifies the returned gym UUID. It requires exact owned, active, confirmed reservation state and a matching class ID/start time. It permits only the documented millisecond-zero Core format, recognized IANA timezone, unambiguous wall time, and a nonpositive late-cancel offset within seven days. Unknown values fail closed. It refuses late cancellation and requests within 30 seconds of the cutoff, with no override.

The server still decides eligibility and penalties. The mutation carries no observed atomic cutoff or fee constraint; a local early-window check is not a server-side price guarantee. Separate penalty terms must be respected. Waitlist removal, late cancellation, membership cancellation, refunds, and other state transitions are deliberately unsupported.

## Outcomes and verification

An acknowledged matching reservation UUID is followed by an independent upcoming-reservations read. Success requires the selected reservation to be absent or explicitly inactive/cancelled. Other reservations are never changed. Network/5xx/malformed responses, wrong receipt IDs, failed reconciliation, or a still-active reservation are not success and never trigger automatic resubmission. A GraphQL error is reported as an error, not a successful cancellation. Read back reservations and server-provided pass usage after any uncertain write.

Offline tests exercise the request document and variables with synthetic IDs, member-token transport, default preview behavior, selection and policy guards, time boundaries, readback, and unknown outcomes. The live verification below was performed only after establishing this contract and passing offline tests.

## Authorized live verification — December 6, 2026

The rebuilt release CLI completed one explicitly authorized early cancellation through its normal authenticated member session. No write was used to discover the contract. Identifiers and account details are omitted from this report.

1. A fresh reservation read independently confirmed both the reservation to retain and the exact reservation to cancel. Neither was waitlisted.
2. The read-only cancellation preview verified ownership, matching class occurrence, the authenticated gym timezone `America/Los_Angeles`, and the current `registrationLateCancelOffset` of `-720` minutes. For a class starting December 7 at noon Pacific, the late window began December 7 at midnight Pacific (`2026-12-07T08:00:00Z`). The cancellation was submitted before that cutoff.
3. One `CancelReservation` mutation was submitted. The CLI received the matching reservation UUID acknowledgment and independently verified that reservation was absent from upcoming reservations.
4. An additional fresh reservation read confirmed the retained reservation was still active and reserved, and that no entry remained for the cancelled occurrence.
5. A fresh subscription read showed one credit restored to the affected pass. Its reported late-cancellation count remained zero; the other active pass's balance was unchanged.

The rebuilt executable initially required a bounded wait for a user-approved macOS Keychain dialog; the authenticated read then succeeded. The CLI did not inspect credentials directly or change Keychain permissions. No cancellation was submitted during the blocked read, and the eventual mutation was not retried.

This verifies one early cancellation and credit restoration. It does not establish late-cancellation fees, refunds, membership cancellation, waitlist removal, all plan types, or universal server behavior. No billing ledger was queried to make a separate charge-status claim. Raw responses were not added to the November capture catalog, schemas or example counts; this is a separate live-verification report.
