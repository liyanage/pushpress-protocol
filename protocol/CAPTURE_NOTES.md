# Evidence boundaries and preservation

## Sources

The specification describes HTTP exchanges observed on November 21, 2026, involving these service origins:

- Core API: `https://api.pushpress.com`.
- Train API: `https://trainapi.pushpress.com`.
- Gym purchase website: `https://{gymSubdomain}.pushpress.com`.

The operation catalog groups 357 exchanges into 35 operations. Each example retains its request/response association, timestamp, and flow identifier. Viewer-port values identify the original evidence batches; they are not service ports or protocol requirements.

## Preservation and redaction

This repository contains redacted structured examples, observed schemas, exact GraphQL query documents, and evidence references. Raw archives, decoded private responses, credentials, and the original recording are excluded.

Fixtures preserve protocol structure, selected plan/workout names, numeric business values, and status/error messages. They are not anonymized statistical data. Some opaque numeric IDs remain illustrative data, while core string identifiers and UUIDs are replaced consistently. Use real authorized identifiers only at runtime.

Saved-payment references, card metadata, community-feed messages/media/pagination links, and local network identifiers were removed or replaced with placeholders before publication. The clock evidence contains only timing crops.

## Representation limits

The operation catalog excludes unrelated background traffic and static web resources. HTML purchase pages are represented by their parsed `__NEXT_DATA__` payload, with sensitive values replaced. Their schemas describe this normalized evidence form, not an alternative server JSON endpoint.

The schemas describe observed values and shapes rather than a vendor-issued contract. Repeated requests and returned configuration flags do not establish that those calls are prerequisites for every workflow. Unobserved authentication, payment, reservation, and workout-write behavior remains explicitly outside the specification.

The saved example files are the durable record. No running capture infrastructure is needed to use the documentation or Swift client.
