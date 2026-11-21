# Recorded API exchange timeline

Observation date: November 21, 2026. Times are **America/Los_Angeles (PST, UTC−08:00)**. Timestamps identify request starts; they are not response-completion times.

## Exchange sequence

| Time (PST) | Operation | Observed outcome |
|---|---|---|
| 07:39:49.49 onward | Calendar range for November 27 | HTTP 200 with the class list. |
| 07:39:55.51 | `GetClass` | `cal-strongfit-example`: capacity six, two available spots. |
| 07:39:57.64 | `CreateReservation` with `sub_old_10pack` | HTTP 200 with GraphQL errors: out of sessions, code `BAD_REQUEST`, nested status 400. |
| 07:40:05.04 | `/v2/user/me` | Member and subscription state. Later subscription queries independently corroborate the exhausted pass. |
| 07:40:25.55–07:40:27.74 | Authenticated `/landing/plans?userUuid=...&JWT=...` | Plan catalog, followed by profile, password-status, and billing-bootstrap requests. |
| 07:40:33.64; 07:41:13.50 | `/landing/plans` | Further catalog responses. |
| 07:42:21.24 | `/landing/plans/plan_inactive_single_dropin` | HTTP 307 redirect to `/landing/plans`. |
| 07:42:35.64–07:42:36.96 | `/landing/plans/plan_existing_clients_10pack` and invoice preview | Direct checkout data; total 520 USD. |
| 07:42:41.28–07:42:47.05 | Profile-status, `Login`, profile and password-status queries | Member credentials returned; omitted from the documentation. |
| 07:42:53.20–07:42:56.35 | Saved billing retrieval, invoice preview, subscription purchase | First purchase request uses `acknowledgeDuplicatePlan=false`. |
| 07:42:56.35; 07:43:00.34 | Purchase and explicit duplicate acknowledgment | First response requires confirmation; second returns `SubscriptionPurchaseResult` and creates `sub_new_10pack`. |
| 07:43:06.64–07:43:09.08 | Unsigned documents and calendar lookup | No reservation mutation in this website sequence. |
| 07:43:20.21 | `GetUserSubscriptions` | Old pass remains exhausted; new pass has ten available entries and a November 21–May 21 term. |
| 07:43:43.35–07:43:45.26 | Calendar range and `GetClass` | Same occurrence as the rejected reservation attempt. |
| 07:43:54.99 | `CreateReservation` with `sub_new_10pack` | New registration UUID, without GraphQL errors. |
| 07:43:55.35–07:43:55.63 | Class details, upcoming reservations, calendar range | Follow-up reads corroborate the successful reservation. |

Identifiers in this table are stable synthetic substitutes. Original flow IDs below correlate the exchanges with retained evidence without including credentials.

## Key exchange references

| Event | Viewer | Flow ID |
|---|---:|---|
| Initial class details | 8083 | `c2eeaa70-2a44-44f7-ac36-c3c1ad5006fa` |
| Exhausted-pass rejection | 8083 | `e5e59a4b-dd9a-4f6c-acb3-13e0555ee734` |
| Authenticated purchase catalog | 8081 | `b755689b-331d-480e-829f-b6303d87c444` |
| Old link redirect | 8081 | `9459cf53-660c-424b-82ee-4deda81d63d3` |
| Direct ten-pack checkout | 8081 | `777b6a82-ea1c-4a38-a916-153428d6ddc4` |
| First invoice preview | 8081 | `9c742c80-a312-4742-b9a2-6ece7cde4976` |
| Browser login | 8081 | `ddcc21d5-6258-4dc8-ab1e-425828d62f8b` |
| Duplicate-plan confirmation required | 8081 | `1569a061-7c2d-4305-888c-1ebaf32ee599` |
| Completed purchase | 8081 | `44ed60f2-1324-4945-a73c-2d76177f9269` |
| Refreshed old/new subscriptions | 8083 | `478daefa-d049-47b0-be62-dea3ce4fb2e9` |
| Successful reservation | 8083 | `db44a568-6230-40dd-a770-db9b518c9e8a` |

For an active local viewer, flow URLs have the form `http://127.0.0.1:<port>/#/flows/<flow-id>`. The saved example files are the durable record; live viewer state may disappear when mitmweb stops.

## Protocol conclusions

1. An exhausted pass can remain active; active status alone is not an available-credit check.
2. A plan can have a working direct checkout URL while being absent from general listings.
3. Duplicate-plan confirmation and completed purchase are distinct response states.
4. The successful reservation references the newly purchased subscription UUID and the originally requested class occurrence.
5. A purchase confirmation alone does not establish that a class reservation exists.

Workout GET requests were recorded later and are documented separately in [PROTOCOL.md](PROTOCOL.md#11-workouts-and-existing-results-train-api). No workout-result write was observed.
