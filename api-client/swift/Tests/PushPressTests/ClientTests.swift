import Foundation
import Testing
@testable import PushPress

private let gymURL = URL(string: "https://example-gym.pushpress.com")!
private let planID = "plan_existing_clients_10pack"
private let billingID = "bil_example_e0bf9523"
private let classID = "cal-strongfit-example"

private func fixture(_ name: String, extension suffix: String = "json") throws -> Data {
    try Data(contentsOf: #require(Bundle.module.url(forResource: name, withExtension: suffix, subdirectory: "Fixtures")))
}

private func response(_ name: String, extension suffix: String = "json") throws -> HTTPResponse {
    HTTPResponse(status: 200, data: try fixture(name, extension: suffix))
}

private func object(_ data: Data) throws -> [String: Any] {
    try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
}

private func session(expiry: Date? = nil) -> Session {
    Session(gymURL: gymURL, clientUUID: "client_example", userUUID: "usr_member",
            clientUserUUID: "client_user_member", accessToken: "test-member-token", expiresAt: expiry)
}

private actor MockTransport: HTTPTransport {
    var responses: [HTTPResponse]
    var requests: [URLRequest] = []

    init(_ responses: [HTTPResponse]) { self.responses = responses }

    func send(_ request: URLRequest) async throws -> HTTPResponse {
        requests.append(request)
        guard !responses.isEmpty else { throw URLError(.networkConnectionLost) }
        return responses.removeFirst()
    }
}

private func client(_ responses: [HTTPResponse], session stored: Session? = session()) throws -> (PushPressClient, MockTransport) {
    let transport = MockTransport(responses)
    return (try PushPressClient(gymURL: gymURL, session: stored, transport: transport), transport)
}

private func purchaseClient(_ suffix: [HTTPResponse] = []) throws -> (PushPressClient, MockTransport) {
    try client([response("plan", extension: "html"), response("billing"), response("preview")] + suffix)
}

private func quote(_ client: PushPressClient) async throws -> PurchaseQuote {
    try await client.prepareTenClassPassPurchase(planID: planID, billingID: billingID)
}

@Test func loginBootstrapsPublicTokenThenUsesMemberToken() async throws {
    let (client, transport) = try client([
        response("bootstrap", extension: "html"), response("login"), response("profile"),
    ], session: nil)
    let result = try await client.login(email: "member@example.invalid", password: "test-password")
    #expect(result.clientUUID == "client_example")
    #expect(result.clientUserUUID == "client_user_member")
    #expect(result.userUUID == "usr_member")
    #expect(result.refreshToken == "test-refresh-token")
    let requests = await transport.requests
    #expect(requests.count == 3)
    #expect(requests[0].url?.path == "/landing/plans")
    #expect(requests[0].value(forHTTPHeaderField: "Authorization") == nil)
    #expect(requests[1].value(forHTTPHeaderField: "Authorization") == "Bearer test-public-token")
    #expect(requests[2].value(forHTTPHeaderField: "Authorization") == "Bearer test-member-token")
    let body = try object(#require(requests[1].httpBody))
    let variables = try #require(body["variables"] as? [String: Any])
    let input = try #require(variables["input"] as? [String: String])
    #expect(body["operationName"] as? String == "Login")
    #expect(input == ["email": "member@example.invalid", "password": "test-password", "clientUuid": "client_example"])
}

@Test func expiredSessionDoesNotSendCredentials() async throws {
    let (client, transport) = try client([], session: session(expiry: Date(timeIntervalSince1970: 1)))
    await #expect(throws: PushPressError.self) { try await client.subscriptions() }
    #expect(await transport.requests.isEmpty)
}

@Test func preservesPerPassAccountingIncludingExhaustedActivePass() async throws {
    let (client, _) = try client([response("subscriptions")])
    let passes = try await client.subscriptions()
    let old = try #require(passes.first { $0.uuid == "sub_old_10pack" })
    let new = try #require(passes.first { $0.uuid == "sub_new_10pack" })
    #expect(old.active && old.status == "active")
    #expect(old.currentPeriodUsage?.available == 0)
    #expect(new.currentPeriodUsage?.available == 9)
    #expect(old.currentPeriodUsage?.lateCancels == 2)
}

@Test func calendarPaginatesAndPreservesRawGymTime() async throws {
    var first = try object(fixture("calendar"))
    var page = try #require(first["data"] as? [String: Any])
    page["hasMore"] = true
    first["data"] = page
    let second: [String: Any] = ["data": ["page": 2, "hasMore": false, "data": []]]
    let (client, transport) = try client([
        HTTPResponse(status: 200, data: JSONSerialization.data(withJSONObject: first)),
        HTTPResponse(status: 200, data: JSONSerialization.data(withJSONObject: second)),
    ])
    let items = try await client.classes(on: "2026-11-21")
    #expect(items.first?.startDateTime == "2026-11-21T09:00:00.000Z")
    let requests = await transport.requests
    let lastURL = try #require(requests.last?.url)
    let query = try #require(URLComponents(url: lastURL, resolvingAgainstBaseURL: false)?.queryItems)
    #expect(query.contains(URLQueryItem(name: "page", value: "2")))
    #expect(query.contains(URLQueryItem(name: "date", value: "2026-11-21")))
    #expect(requests.count == 2)
}

@Test func invalidDateIsRejectedBeforeNetwork() async throws {
    let (client, transport) = try client([])
    await #expect(throws: PushPressError.self) { try await client.classes(on: "2026-02-30") }
    #expect(await transport.requests.isEmpty)
}

@Test func classFullnessUsesServerCapacityAndAvailableSpots() async throws {
    let (client, _) = try client([response("class")])
    let details = try await client.classDetails(id: classID)
    #expect(details.attendanceCap == 6)
    #expect(details.spotsAvailable == 2)
    #expect(details.slotsUnavailable == 4)
}

@Test func bookingUsesMembershipAndClientUserIdentity() async throws {
    let (client, transport) = try client([response("class"), response("subscriptions"), response("booking-success")])
    let result = try await client.book(classID: classID, subscriptionID: "sub_new_10pack")
    #expect(!result.uuid.isEmpty)
    let requests = await transport.requests
    let body = try object(#require(requests.last?.httpBody))
    let variables = try #require(body["variables"] as? [String: String])
    #expect(variables == ["clientUserUuid": "client_user_member", "calendarItemUuid": classID,
                          "subscriptionUuid": "sub_new_10pack", "source": "member_app_ios"])
    #expect(requests.count == 3)
}

@Test func exhaustedPassCannotBeBookedLocally() async throws {
    let (client, transport) = try client([response("class"), response("subscriptions")])
    await #expect(throws: PushPressError.self) { try await client.book(classID: classID, subscriptionID: "sub_old_10pack") }
    #expect(await transport.requests.count == 2)
}

@Test func http200GraphQLErrorIsNotBookingSuccess() async throws {
    let (client, transport) = try client([response("class"), response("subscriptions"), response("booking-error")])
    do {
        _ = try await client.book(classID: classID, subscriptionID: "sub_new_10pack")
        Issue.record("Expected the server-side session-credit rejection")
    } catch PushPressError.graphQL(let issues) {
        #expect(issues.first?.message == "You are out of sessions for this class.")
        #expect(issues.first?.extensions?.code == "BAD_REQUEST")
    }
    #expect(await transport.requests.count == 3)
}

@Test func lostBookingResponseIsUnknownAndNeverRetried() async throws {
    let (client, transport) = try client([response("class"), response("subscriptions")])
    do {
        _ = try await client.book(classID: classID, subscriptionID: "sub_new_10pack")
        Issue.record("Expected an unknown outcome")
    } catch PushPressError.mutationOutcomeUnknown(let operation) {
        #expect(operation == "CreateReservation")
    }
    #expect(await transport.requests.count == 3)
}

@Test func preparePurchaseIsReadOnlyAndUsesCorrectBillingQuery() async throws {
    let (client, transport) = try purchaseClient()
    let quote = try await quote(client)
    #expect(quote.invoice.total == Decimal(520))
    #expect(quote.invoice.currency == "USD")
    #expect(quote.plan.limitCheckinsQuantity == 10)
    let requests = await transport.requests
    #expect(requests.count == 3)
    #expect(requests[1].url?.query == "user_uuid=usr_member")
    #expect(!requests.contains { $0.url?.path.hasSuffix("/purchase") == true })
}

@Test func duplicatePurchaseRequiresExplicitAcknowledgmentAndQuoteIsSingleUse() async throws {
    let (client, transport) = try purchaseClient([
        response("preview"), response("purchase-duplicate"), response("preview"), response("purchase-success"),
    ])
    let quote = try await quote(client)
    let result = try await client.purchase(quote, authorization: PurchaseAuthorization(maximumTotal: 520, currency: "USD"))
    guard case .requiresDuplicateConfirmation(let duplicate) = result else { Issue.record("Expected duplicate confirmation"); return }
    #expect(duplicate.subscriptionUuid == "sub_old_10pack")
    #expect(await transport.requests.count == 5)
    let acknowledged = try await client.purchase(quote, authorization: PurchaseAuthorization(maximumTotal: 520, currency: "USD", acknowledgeDuplicatePlan: true))
    guard case .purchased(let pass) = acknowledged else { Issue.record("Expected a purchased pass"); return }
    #expect(pass.uuid == "sub_new_10pack")
    let requests = await transport.requests
    let first = try object(#require(requests[4].httpBody))
    let second = try object(#require(requests[6].httpBody))
    #expect(first["acknowledgeDuplicatePlan"] as? Bool == false)
    #expect(second["acknowledgeDuplicatePlan"] as? Bool == true)
    #expect(second["userUuid"] as? String == "usr_member")
    #expect(second["discount"] is NSNull)
    #expect(second["billing"] as? String == billingID)
    #expect(requests[6].url?.path == "/v2/subscription/client_example/subscription/purchase")
    await #expect(throws: PushPressError.self) {
        try await client.purchase(quote, authorization: PurchaseAuthorization(maximumTotal: 520, currency: "USD"))
    }
    #expect(await transport.requests.count == 7)
}

@Test func spendingLimitAndCurrencyAreEnforcedBeforePurchase() async throws {
    let (client, transport) = try purchaseClient()
    let quote = try await quote(client)
    for authorization in [PurchaseAuthorization(maximumTotal: 519, currency: "USD"), PurchaseAuthorization(maximumTotal: 520, currency: "EUR")] {
        do {
            _ = try await client.purchase(quote, authorization: authorization)
            Issue.record("Expected spending limit enforcement")
        } catch PushPressError.spendingLimitExceeded {}
    }
    #expect(await transport.requests.count == 3)
}

@Test func changedTotalRequiresNewQuote() async throws {
    let changed = Data(#"{"success":true,"status":200,"data":{"subtotal":525,"total":525,"currency":"USD"}}"#.utf8)
    let (client, transport) = try purchaseClient([HTTPResponse(status: 200, data: changed)])
    let quote = try await quote(client)
    do {
        _ = try await client.purchase(quote, authorization: PurchaseAuthorization(maximumTotal: 600, currency: "USD"))
        Issue.record("Expected the changed quote to be rejected")
    } catch PushPressError.quoteChanged {}
    #expect(await transport.requests.count == 4)
}

@Test(arguments: [200, 502]) func unreadableOrFailedPurchaseIsUnknownAndConsumesQuote(status: Int) async throws {
    let (client, transport) = try purchaseClient([response("preview"), HTTPResponse(status: status, data: Data("not-json".utf8))])
    let quote = try await quote(client)
    do {
        _ = try await client.purchase(quote, authorization: PurchaseAuthorization(maximumTotal: 520, currency: "USD"))
        Issue.record("Expected an unknown outcome")
    } catch PushPressError.mutationOutcomeUnknown(let operation) {
        #expect(operation == "purchase")
    }
    await #expect(throws: PushPressError.self) {
        try await client.purchase(quote, authorization: PurchaseAuthorization(maximumTotal: 520, currency: "USD"))
    }
    #expect(await transport.requests.count == 5)
}

@Test func stalePlanLinkDoesNotSelectADifferentPlan() async throws {
    let (client, _) = try client([response("bootstrap", extension: "html")])
    do {
        _ = try await client.plan(id: "plan_removed")
        Issue.record("Expected unavailable plan")
    } catch PushPressError.planUnavailable {}
}

@Test func upcomingReservationsCanReconcileWrites() async throws {
    let (client, _) = try client([response("reservations")])
    let reservations = try await client.upcomingReservations()
    #expect(!reservations.isEmpty)
    #expect(reservations.contains { $0.calendarItemUuid == classID })
}

@Test func redirectsCannotForwardCredentialsOrReplayWrites() {
    let origin = URLRequest(url: URL(string: "https://api.pushpress.com/one")!)
    let sameOrigin = URLRequest(url: URL(string: "https://api.pushpress.com/two")!)
    let otherOrigin = URLRequest(url: URL(string: "https://example.invalid/two")!)
    #expect(RedirectPolicy.permits(original: origin, redirected: sameOrigin))
    #expect(!RedirectPolicy.permits(original: origin, redirected: otherOrigin))
    var write = origin
    write.httpMethod = "POST"
    #expect(!RedirectPolicy.permits(original: write, redirected: sameOrigin))
}
