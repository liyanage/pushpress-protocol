# PushPress client and protocol

This project contains a protocol specification describing observed member API and website exchanges, plus a Swift library and macOS CLI implementing the member workflows.

| Directory | Contents |
|---|---|
| [protocol/](protocol/README.md) | Reverse-engineered specification, operation catalog, schemas, redacted examples, GraphQL documents, exchange timeline, evidence notes, and validation tools |
| [api-client/swift/](api-client/swift/CLIENT.md) | Swift package, CLI, usage guide, and offline tests |

Start with the [protocol specification](protocol/PROTOCOL.md), the [OpenAPI description](protocol/openapi.yaml) and its [coverage/validation guide](protocol/OPENAPI.md), or the [Swift client guide](api-client/swift/CLIENT.md).

To validate the protocol artifacts from the project root (requires Python 3 and `jsonschema`):

```sh
python3 protocol/tools/validate_assets.py
```

To build and test the Swift package:

```sh
cd api-client/swift
swift build
swift test
```
