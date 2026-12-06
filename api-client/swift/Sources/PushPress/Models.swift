import Foundation

public struct Session: Codable, Sendable {
    public let gymURL: URL
    public let clientUUID: String
    public let userUUID: String
    public let clientUserUUID: String
    public let accessToken: String
    public let refreshToken: String?
    public let expiresAt: Date?

    public init(gymURL: URL, clientUUID: String, userUUID: String, clientUserUUID: String,
                accessToken: String, refreshToken: String? = nil, expiresAt: Date? = nil) {
        self.gymURL = gymURL
        self.clientUUID = clientUUID
        self.userUUID = userUUID
        self.clientUserUUID = clientUserUUID
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
    }
}

public struct Gym: Codable, Sendable {
    public let uuid: String
    public let company: String
    public let currencyIso: String
    public let timezone: String
}

public struct PlanPrice: Codable, Sendable {
    public let planPriceUuid: String
    public let amount: Decimal
    public let setupFee: Decimal
    public let interval: Int
    public let recursForever: Bool
    public let occurrences: Int
}

public struct PurchasePlan: Codable, Sendable {
    public let planUuid: String
    public let clientUuid: String
    public let name: String
    public let active: Bool
    public let type: String
    public let amount: Decimal
    public let limitCheckinsQuantity: Int?
    public let prices: [PlanPrice]
    public let showOnMemberPortal: Bool?
    public let showOnLandingPages: Bool?
}

public struct PeriodUsage: Codable, Sendable {
    public let available: Int
    public let limit: Int
    public let checkins: Int
    public let lateCancels: Int
    public let reservations: Int
    public let noShows: Int
    public let waitlists: Int
    public let periodStart: String
    public let periodEnd: String
}

public struct SubscriptionPlan: Codable, Sendable {
    public let uuid: String
    public let name: String
    public let allowCheckins: Bool?
    public let hasCalendarItemTypeRestriction: Bool?
}

public struct Subscription: Codable, Sendable {
    public let uuid: String
    public let active: Bool
    public let status: String
    public let startDate: String
    public let endDate: String
    public let plan: SubscriptionPlan
    public let currentPeriodUsage: PeriodUsage?
}

public struct CalendarItem: Codable, Sendable {
    public let uuid: String
    public let title: String
    public let startDateTime: String
    public let endDateTime: String
    public let attendanceCap: Int
    public let spotsAvailable: Int
}

public struct ClassDetails: Codable, Sendable {
    public let uuid: String
    public let title: String
    // The capture's Z-suffixed times displayed as gym-local wall times; leave them uninterpreted.
    public let rawStartTime: String
    public let rawEndTime: String
    public let attendanceCap: Int
    public let spotsAvailable: Int
    public let registrationStartOffsetInMins: Int
    public let registrationEndOffsetInMins: Int
    public let registrationLateCancelOffset: Int

    public var slotsUnavailable: Int { max(0, attendanceCap - spotsAvailable) }
}

public struct Reservation: Codable, Sendable {
    public let uuid: String
    public let calendarItemUuid: String?
    public let reservationTitle: String?
    public let rawStartTime: String?
    public let rawStatus: String?
    public let isActive: Bool?
    public let isCancelled: Bool?
    public let waitlisted: Bool?
    public let lateCancel: Bool?
    public let user: String?
    public let clientUuid: String?
    public let clientUserUuid: String?
    public let subscription: String?
}

public struct CancellationPreview: Encodable, Sendable {
    public let reservationID: String
    public let classID: String
    public let title: String
    public let gymTimezone: String
    public let classStart: Date
    public let lateCancellationBegins: Date
    public let subscriptionID: String?
}

public struct CancellationResult: Encodable, Sendable {
    public let reservationID: String
    public let classID: String
    /// The mutation acknowledged this ID and a separate reservation read found it cancelled or absent.
    public let status: String
}

public struct BillingMethod: Codable, Sendable {
    public let uuid: String
    public let billingBrand: String?
    public let billingLastFour: String?
    public let isActive: Bool
    public let isDeleted: Bool
    public let isPrimary: Bool?
    public let isVerified: Bool?
}

public struct InvoicePreview: Codable, Sendable, Equatable {
    public let subtotal: Decimal
    public let total: Decimal
    public let currency: String
    public let totalLessTxFeesAndTaxes: Decimal?
}

public struct PurchaseQuote: Encodable, Sendable {
    public let id: UUID
    public let plan: PurchasePlan
    public let price: PlanPrice
    public let billing: BillingMethod
    public let invoice: InvoicePreview
    public let createdAt: Date
}

public struct PurchaseAuthorization: Sendable {
    public let maximumTotal: Decimal
    public let currency: String
    public let acknowledgeDuplicatePlan: Bool

    public init(maximumTotal: Decimal, currency: String, acknowledgeDuplicatePlan: Bool = false) {
        self.maximumTotal = maximumTotal
        self.currency = currency.uppercased()
        self.acknowledgeDuplicatePlan = acknowledgeDuplicatePlan
    }
}

public struct DuplicatePlan: Codable, Sendable {
    public let message: String
    public let planUuid: String
    public let subscriptionUuid: String
    public let planName: String
}

public struct PurchasedSubscription: Codable, Sendable {
    public let uuid: String
    public let active: Bool
    public let status: String
    public let amount: Decimal
    public let limitCheckins: Int
    public let startDate: String
    public let endDate: String
    public let invoiceUuid: String?
}

public enum PurchaseOutcome: Sendable {
    case requiresDuplicateConfirmation(DuplicatePlan)
    case purchased(PurchasedSubscription)
}

public struct GraphQLIssue: Codable, Sendable {
    public struct Extensions: Codable, Sendable {
        public let code: String?
    }
    public let message: String
    public let extensions: Extensions?
}

public enum PushPressError: Error, LocalizedError, Sendable {
    case invalidInput(String)
    case notAuthenticated
    case sessionExpired
    case sessionChanged
    case httpStatus(Int)
    case invalidResponse(String)
    case graphQL([GraphQLIssue])
    case planUnavailable
    case staleQuote
    case quoteChanged
    case spendingLimitExceeded
    case mutationOutcomeUnknown(String)

    public var errorDescription: String? {
        switch self {
        case .invalidInput(let text): return text
        case .notAuthenticated: return "Log in first."
        case .sessionExpired: return "The session has expired. Log in again; token refresh is not documented."
        case .sessionChanged: return "The session changed during the operation. Start again."
        case .httpStatus(let status): return "The API returned HTTP \(status)."
        case .invalidResponse(let detail): return "Unexpected server response: \(detail)."
        case .graphQL(let issues): return issues.map(\.message).joined(separator: "; ")
        case .planUnavailable: return "The direct plan link did not return the requested active plan."
        case .staleQuote: return "The purchase quote is expired, consumed, or belongs to another client. Prepare a new quote."
        case .quoteChanged: return "The purchase total or currency changed. Review a new quote before purchasing."
        case .spendingLimitExceeded: return "The quote exceeds the authorized amount or uses a different currency."
        case .mutationOutcomeUnknown(let operation):
            return "The outcome of \(operation) is unknown. Check memberships/reservations before retrying; no automatic retry was made."
        }
    }
}
