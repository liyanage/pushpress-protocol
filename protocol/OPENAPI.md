# OpenAPI description of the observed API

[openapi.yaml](openapi.yaml) is an **unofficial, partial OpenAPI 3.1.1 description**, generated from the captured [catalog](catalog.json) and referencing all 70 existing [JSON Schemas](schemas/). OpenAPI 3.1 supports their JSON Schema 2020-12 dialect. The description is suitable for documentation and inspection; it is not a complete vendor contract or permission to execute operations.

## Coverage

| Surface | Representation |
|---|---|
| 16 Core REST routes | Native HTTP operations, path/query parameters and observed request/response schemas |
| 3 Train routes | Native operations with the observed separate Train server |
| 3 gym website routes | A gym-subdomain server template; JSON public config, HTML plan pages and observed redirect |
| 13 captured GraphQL operations | One `POST /v2/graph/graphql` operation, with each native document and snapshot linked in `x-graphql-operations` |
| `CancelReservation` | A fourteenth linked GraphQL operation, separately labeled vendor-source and live-verified; see [CANCELLATION.md](CANCELLATION.md) |

There are **23 HTTP operations**, not 36 distinct HTTP paths. GraphQL operations sharing the same endpoint are never turned into invented REST routes. The original catalog still contains 35 captured operation groups and 357 exchanges. Cancellation is a later supplement, not an additional original capture.

## Evidence and incomplete contracts

- `x-evidence.level` distinguishes `captured`, `vendor-source-and-live-verified`, `observed-and-generalized`, and `unknown` evidence. Endpoint coverage is explicitly partial. Captured operations link their catalog IDs, sample counts, examples and original schemas.
- All existing schemas are reused by local `$ref`, not copied or silently tightened. Their `x-observed-always-present` markers describe samples, not required fields. Null-only types, empty arrays and observed unions can be narrower than the real API. They must not be treated as exhaustive server constraints or used to reject all unseen responses.
- Path parameters are required because the documented URL template needs them. Query and REST-body requiredness is unknown; `required: false` is an intentional conservative description, **not evidence that the server accepts omission**. `x-requiredness: unknown` preserves that distinction. GraphQL's observed single-document transport requires `query`; the cancellation document establishes its required String variable. A full GraphQL SDL schema, all return types and all argument constraints remain unknown.
- Observed HTTP statuses are listed. `default` stands for unobserved, unspecified responses, without inventing an error schema or claiming particular 4xx/5xx behavior. GraphQL HTTP 200 can contain errors; the permissive envelope is not a success validator.
- Bearer transport is documented with `bearerAuth`. `x-observed-auth-roles` distinguishes public and member contexts; these are not OAuth scopes. Observing a token does not prove its necessity, and observing no Authorization header does not prove unrestricted access. The token-verification route carries sensitive material in its path. The website's optional `JWT` query parameter is likewise sensitive. No real credentials or production identifiers are supplied as examples.
- The gym host template generalizes one observed gym; other gyms were not tested. The default subdomain is a synthetic placeholder. JSON response media types follow the protocol's documented encoding; normalized response examples do not retain response headers, so this evidence limit is explicit.

## Transport adaptations

The capture request schema describes an envelope `{pathParameters, query, body}`. OpenAPI parameters reference its individual fields, and request bodies reference only `#/properties/body`. Sending the entire capture envelope would be incorrect.

Capture query values are normalized to arrays. The observed repeated `include` key uses an array with `style: form` and `explode: true`, reproducing `include=subscriptions&include=linkedAccounts`. Parameters observed only once per request use their item schema as a wire string. Repetition support remains unknown for those parameters; no numeric/boolean coercion is inferred from string values.

Some captured GET request bodies are empty objects. Their significance is unverified, so the OpenAPI view does not prescribe GET bodies. It retains the original snapshot reference and an explicit note. A future nonempty GET body makes generation fail for review instead of silently discarding it.

Plan-page fixtures contain extracted `nextData` or `redirectLocation` objects. Those are **not JSON wire responses**. OpenAPI describes HTTP 200 as `text/html`, and HTTP 307 with a Location header. `x-normalized-capture-schema` points to the extracted data schema separately. HTML bootstrap extraction still requires application logic documented in [PROTOCOL.md](PROTOCOL.md).

Core class timestamps can have a `Z` suffix while representing gym-local wall time. Existing string schemas remain unchanged: no `format: date-time` or automatic UTC conversion is added. Eligibility, late-cancel policy, duplicate-purchase confirmation, ambiguous-write reconciliation and other workflows remain in the protocol and client guides; OpenAPI does not enforce them.

## Generate and validate offline

From the repository root, use an isolated environment (Python 3.9 or newer):

```sh
python3 -m venv /tmp/pushpress-openapi-venv
/tmp/pushpress-openapi-venv/bin/python -m pip install -r protocol/tools/requirements-openapi.txt
/tmp/pushpress-openapi-venv/bin/python protocol/tools/generate_openapi.py
/tmp/pushpress-openapi-venv/bin/python protocol/tools/validate_openapi.py
```

Dependency installation needs package-index access. Generation and validation use only local files and never access PushPress, Keychain or account state. The validator resolves `$ref` locally within the checkout before invoking the standards validator; it does not fetch remote schemas.

The validator checks:

- OpenAPI 3.1 structure using `openapi-spec-validator`, and every local schema reference including evidence extensions.
- Complete catalog coverage, unique operation IDs, correct service origins and native GraphQL-document references.
- All 357 captured request/response pairs against the original schemas and their OpenAPI wire projections, including repeated parameters, body extraction and the HTML/redirect exception.
- Evidence labels, sensitive-data placeholders, documentation links, and exact reproducibility of the generated file.

To check generation without writing:

```sh
/tmp/pushpress-openapi-venv/bin/python protocol/tools/generate_openapi.py --check
```

Edit [tools/generate_openapi.py](tools/generate_openapi.py) for mapping decisions or supplements, and edit source catalog/schema evidence only when supported by new observations. Regenerate `openapi.yaml`; do not hand-edit the generated document. The pinned direct tooling dependencies are in [requirements-openapi.txt](tools/requirements-openapi.txt).

Open the YAML with an OpenAPI 3.1-capable viewer that can resolve local external `$ref` files. Keep `schemas/` alongside it. GraphQL-aware tools should use the linked native documents; no full server schema has been reconstructed. Generated clients still need manual review of evidence limits, auth context, timestamps and write safeguards.
