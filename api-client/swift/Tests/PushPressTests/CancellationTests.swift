import Foundation
import Testing
@testable import PushPress

private let cancellationGym = URL(string: "https://example-gym.pushpress.com")!
private let testSession = Session(gymURL: cancellationGym, clientUUID: "client_example", userUUID: "usr_member",
                                  clientUserUUID: "client_user_member", accessToken: "synthetic-member-token")
private func jsonResponse(_ object: [String: Any], status: Int = 200) throws -> HTTPResponse {
    HTTPResponse(status: status, data: try JSONSerialization.data(withJSONObject: object))
}
private func reservation(_ changes: [String: Any] = [:]) -> [String: Any] {
    var value: [String: Any] = ["uuid": "res_noon", "calendarItemUuid": "cal_noon", "reservationTitle": "StrongFit",
        "rawStartTime": "2036-12-07T12:00:00.000Z", "rawStatus": "reserved", "isActive": true,
        "isCancelled": false, "waitlisted": false, "lateCancel": false, "user": "usr_member",
        "clientUuid": "client_example", "clientUserUuid": NSNull(), "subscription": "sub_old"]
    value.merge(changes) { _, new in new }
    return value
}
private func cancellationReads(changes: [String: Any] = [:], timezone: String = "America/Los_Angeles",
                               classChanges: [String: Any] = [:]) throws -> [HTTPResponse] {
    var details: [String: Any] = ["uuid": "cal_noon", "title": "StrongFit", "rawStartTime": "2036-12-07T12:00:00.000Z",
        "rawEndTime": "2036-12-07T13:00:00.000Z", "attendanceCap": 6, "spotsAvailable": 3,
        "registrationStartOffsetInMins": -10080, "registrationEndOffsetInMins": 0, "registrationLateCancelOffset": -720]
    details.merge(classChanges) { _, new in new }
    return try [jsonResponse(["data": ["reservations": [reservation(changes)]]]),
                jsonResponse(["data": ["getClass": details]]),
                jsonResponse(["uuid": "client_example", "company": "Example Gym", "currencyIso": "USD", "timezone": timezone])]
}
private actor CancellationTransport: HTTPTransport {
    var responses: [HTTPResponse]
    var requests: [URLRequest] = []
    init(_ responses: [HTTPResponse]) { self.responses = responses }
    func send(_ request: URLRequest) async throws -> HTTPResponse {
        requests.append(request)
        guard !responses.isEmpty else { throw URLError(.timedOut) }
        return responses.removeFirst()
    }
}
private func cancellationClient(_ responses: [HTTPResponse]) throws -> (PushPressClient, CancellationTransport) {
    let transport = CancellationTransport(responses)
    return (try PushPressClient(gymURL: cancellationGym, session: testSession, transport: transport), transport)
}

@Test func cancellationPreviewOnlyReadsAndUsesGymWallTime() async throws {
    let (client, transport) = try cancellationClient(cancellationReads())
    let preview = try await client.prepareCancellation(reservationID: "res_noon", classID: "cal_noon")
    #expect(preview.classStart.formatted(.iso8601) == "2036-12-07T20:00:00Z")
    #expect(preview.lateCancellationBegins.formatted(.iso8601) == "2036-12-07T08:00:00Z")
    #expect(preview.subscriptionID == "sub_old")
    let requests = await transport.requests
    #expect(requests.count == 3)
    #expect(requests.last?.url?.path == "/v2/client/client/client_example")
    #expect(requests.allSatisfy { $0.value(forHTTPHeaderField: "Authorization") == "Bearer synthetic-member-token" })
    #expect(!requests.contains { String(decoding: $0.httpBody ?? Data(), as: UTF8.self).contains("mutation") })
}

@Test func cancellationUsesVendorMutationThenIndependentReadback() async throws {
    let receipt = try jsonResponse(["data": ["cancelReservation": ["uuid": "res_noon", "__typename": "Reservation"]]])
    let readback = try jsonResponse(["data": ["reservations": [reservation(["uuid": "res_morning", "calendarItemUuid": "cal_morning"])]]])
    let (client, transport) = try cancellationClient(cancellationReads() + [receipt, readback])
    let result = try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon")
    #expect(result.status == "cancelled")
    let requests = await transport.requests
    #expect(requests.count == 5)
    let requestData = try #require(requests[3].httpBody)
    let body = try #require(JSONSerialization.jsonObject(with: requestData) as? [String: Any])
    #expect(body["operationName"] as? String == "CancelReservation")
    #expect(body["variables"] as? [String: String] == ["reservationId": "res_noon"])
    let query = try #require(body["query"] as? String)
    #expect(query.contains("mutation CancelReservation($reservationId: String!)"))
    #expect(query.contains("cancelReservation(cancelReservationInput: {reservationId: $reservationId})"))
    #expect(requests[3].url?.absoluteString == "https://api.pushpress.com/v2/graph/graphql")
    await #expect(throws: PushPressError.self) { try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon") }
    #expect(await transport.requests.count == 5)
}

@Test(arguments: ["wrong-owner", "wrong-gym", "wrong-client-user", "wrong-class", "waitlisted", "cancelled", "checked-in", "missing-state", "late-cancel"])
func cancellationRejectsUnsafeSelection(kind: String) async throws {
    let changes: [String: Any]
    switch kind {
    case "wrong-owner": changes = ["user": "usr_other"]
    case "wrong-gym": changes = ["clientUuid": "client_other"]
    case "wrong-client-user": changes = ["clientUserUuid": "client_user_other"]
    case "wrong-class": changes = ["calendarItemUuid": "cal_other"]
    case "waitlisted": changes = ["waitlisted": true]
    case "cancelled": changes = ["isCancelled": true]
    case "checked-in": changes = ["rawStatus": "checked-in"]
    case "late-cancel": changes = ["lateCancel": true]
    default: changes = ["isActive": NSNull()]
    }
    let (client, transport) = try cancellationClient(cancellationReads(changes: changes))
    await #expect(throws: PushPressError.self) { try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon") }
    #expect(await transport.requests.count == 1)
}

@Test func cancellationRejectsUnknownPolicyAndChangedOccurrence() async throws {
    for responses in [try cancellationReads(timezone: "Unknown/Zone"),
                      try cancellationReads(classChanges: ["registrationLateCancelOffset": 1]),
                      try cancellationReads(classChanges: ["rawStartTime": "2036-12-07T13:00:00.000Z"])] {
        let (client, transport) = try cancellationClient(responses)
        await #expect(throws: PushPressError.self) { try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon") }
        #expect(await transport.requests.count <= 3)
    }
}

@Test func cancellationPolicyRejectsLateBoundaryUnknownAndDSTAmbiguity() throws {
    let times = try CancellationPolicy.times(rawStart: "2026-12-07T12:00:00.000Z", timezone: "America/Los_Angeles", offsetMinutes: -720)
    #expect(times.cutoff.formatted(.iso8601) == "2026-12-07T08:00:00Z")
    try CancellationPolicy.requireEarly(cutoff: times.cutoff, now: times.cutoff.addingTimeInterval(-31))
    for delta in [-30.0, 0, 1] {
        #expect(throws: PushPressError.self) { try CancellationPolicy.requireEarly(cutoff: times.cutoff, now: times.cutoff.addingTimeInterval(delta)) }
    }
    for raw in ["2026-11-01T01:30:00.000Z", "2026-03-08T02:30:00.000Z", "2026-12-07T12:00:00-08:00", "bad"] {
        #expect(throws: PushPressError.self) { try CancellationPolicy.times(rawStart: raw, timezone: "America/Los_Angeles", offsetMinutes: -720) }
    }
}

@Test(arguments: ["timeout", "malformed", "server-error", "wrong-receipt", "still-reserved", "readback-failed"])
func uncertainCancellationNeverRetries(kind: String) async throws {
    var responses = try cancellationReads()
    switch kind {
    case "timeout": break
    case "malformed": responses.append(HTTPResponse(status: 200, data: Data("invalid".utf8)))
    case "server-error": responses.append(HTTPResponse(status: 503, data: Data()))
    case "wrong-receipt": responses.append(try jsonResponse(["data": ["cancelReservation": ["uuid": "res_other"]]]))
    default:
        responses.append(try jsonResponse(["data": ["cancelReservation": ["uuid": "res_noon"]]]))
        if kind == "still-reserved" { responses.append(try jsonResponse(["data": ["reservations": [reservation()]]])) }
    }
    let (client, transport) = try cancellationClient(responses)
    do {
        _ = try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon")
        Issue.record("Expected uncertain outcome")
    } catch PushPressError.mutationOutcomeUnknown(let operation) { #expect(operation == "CancelReservation") }
    let count = await transport.requests.count
    await #expect(throws: PushPressError.self) { try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon") }
    #expect(await transport.requests.count == count)
}

@Test func cancellationGraphQLErrorIsNotSuccess() async throws {
    let error = try jsonResponse(["errors": [["message": "Cancellation denied"]]])
    let (client, transport) = try cancellationClient(cancellationReads() + [error])
    do {
        _ = try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon")
        Issue.record("Expected server rejection")
    } catch PushPressError.graphQL {}
    #expect(await transport.requests.count == 4)
}

@Test func cancellationRejectsAbsentOrAmbiguousReservationBeforeWrite() async throws {
    for rows in [[], [reservation(), reservation()]] {
        let (client, transport) = try cancellationClient([jsonResponse(["data": ["reservations": rows]])])
        await #expect(throws: PushPressError.self) { try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon") }
        #expect(await transport.requests.count == 1)
    }
}

@Test func cancellationRecognizesExplicitCancelledReadback() async throws {
    let receipt = try jsonResponse(["data": ["cancelReservation": ["uuid": "res_noon"]]])
    let readback = try jsonResponse(["data": ["reservations": [reservation(["isActive": false, "isCancelled": true, "rawStatus": "cancelled"])]]])
    let (client, _) = try cancellationClient(cancellationReads() + [receipt, readback])
    #expect(try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon").status == "cancelled")
}

@Test func cancellationRevalidatesAfterEarlierSuccessfulPreview() async throws {
    let first = try cancellationReads()
    let changed = try cancellationReads(changes: ["waitlisted": true])
    let (client, transport) = try cancellationClient(first + changed)
    _ = try await client.prepareCancellation(reservationID: "res_noon", classID: "cal_noon")
    await #expect(throws: PushPressError.self) { try await client.cancelReservation(reservationID: "res_noon", classID: "cal_noon") }
    #expect(await transport.requests.count == 4)
}
