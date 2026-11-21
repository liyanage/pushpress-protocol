import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct HTTPResponse: Sendable {
    public let status: Int
    public let data: Data

    public init(status: Int, data: Data) {
        self.status = status
        self.data = data
    }
}

public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> HTTPResponse
}

public final class URLSessionTransport: HTTPTransport, Sendable {
    private let session: URLSession

    public init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60
        session = URLSession(configuration: configuration, delegate: RedirectPolicy(), delegateQueue: nil)
    }

    public func send(_ request: URLRequest) async throws -> HTTPResponse {
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            throw PushPressError.invalidResponse("not HTTP")
        }
        return HTTPResponse(status: response.statusCode, data: data)
    }
}

final class RedirectPolicy: NSObject, URLSessionTaskDelegate, Sendable {
    static func permits(original: URLRequest?, redirected: URLRequest) -> Bool {
        guard let original, original.httpMethod == "GET", redirected.httpMethod == "GET",
              let from = original.url, let to = redirected.url else { return false }
        // Never forward bearer credentials to a different origin or redirect a mutation into another request.
        return from.scheme == "https" && to.scheme == "https"
            && from.host == to.host && (from.port ?? 443) == (to.port ?? 443)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
        completionHandler(Self.permits(original: task.originalRequest, redirected: request) ? request : nil)
    }
}
