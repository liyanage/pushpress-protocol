# PushPress member protocol

An implementation-oriented specification of member API and purchase website exchanges observed on November 21, 2026, with a separately evidenced cancellation supplement from December 6, 2026.


Start with [PROTOCOL.md](PROTOCOL.md). It explains authentication, identifiers, schedule queries, reservations, membership accounting, purchasing, Workouts, and failure handling. The exact captured GraphQL documents and observed field structures are separate so an implementation can consume them directly.

| Artifact | Purpose |
|---|---|
| [openapi.yaml](openapi.yaml) | OpenAPI 3.1.1 view of observed HTTP routes, reusing existing JSON Schemas |
| [OPENAPI.md](OPENAPI.md) | OpenAPI coverage, evidence labels, generation and offline validation |
| [PROTOCOL.md](PROTOCOL.md) | Protocol behavior, workflows, endpoint semantics, and implementation guidance |
| [CANCELLATION.md](CANCELLATION.md) | Vendor member-app cancellation contract, safety limits, and authorized live verification |
| [CATALOG.md](CATALOG.md) | Complete index of the 35 captured operation groups, with exact GraphQL documents and links to schemas/examples |
| [VIDEO_TIMELINE.md](VIDEO_TIMELINE.md) | API exchange chronology, timestamps, and flow IDs |
| [catalog.json](catalog.json) | Machine-readable operations, routes, evidence, and artifact locations |
| `graphql/` | The 13 distinct named GraphQL operations, including their selection sets, aliases, and fragments |
| `schemas/` | 70 JSON Schema files describing observed request envelopes and response bodies |
| `examples/` | 357 redacted exchanges, grouped by operation, preserving request/response associations |
| [CAPTURE_NOTES.md](CAPTURE_NOTES.md) | Evidence boundaries, preservation, and redaction |
| [tools/validate_assets.py](tools/validate_assets.py) | Offline schema, reference, and credential-placeholder checks |

This documents the observed protocol extensively; it is not a vendor-issued or exhaustive description of every PushPress API. In particular, workout retrieval and existing scores were captured, but no result-save request was captured. Unobserved operations and unresolved semantics are explicitly listed in the specification.

Examples use synthetic identifiers and credential placeholders. They are fixtures, not executable transactions. Raw passwords, bearer tokens, payment secrets, and the original unredacted captures are not included in this documentation package.

Validation requires Python 3 and `jsonschema`. From this `protocol` directory:

```sh
python3 tools/validate_assets.py
```

For the OpenAPI view, install the pinned tooling in a virtual environment and follow [OPENAPI.md](OPENAPI.md). Its validator also runs the existing capture checks. Generating or validating documentation never calls PushPress.
