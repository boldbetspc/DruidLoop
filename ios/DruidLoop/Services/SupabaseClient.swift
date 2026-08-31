import Foundation

enum SupabaseError: LocalizedError {
    case notConfigured
    case http(Int, String)
    case decoding
    case message(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Supabase is not configured."
        case .http(let code, let body): return "Server \(code): \(body.prefix(180))"
        case .decoding: return "Could not read server response."
        case .message(let s): return s
        }
    }
}

/// Lightweight Supabase REST + Functions client (no SPM dependency required for P1).
actor SupabaseClient {
    static let shared = SupabaseClient()

    private let session: URLSession
    private let baseURL: URL
    private let anonKey: String
    private var accessToken: String?

    init(
        baseURL: URL = AppConfig.supabaseURL,
        anonKey: String = AppConfig.supabaseAnonKey,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.anonKey = anonKey
        self.session = session
    }

    func setAccessToken(_ token: String?) {
        accessToken = token
    }

    var bearer: String { accessToken ?? anonKey }

    func invoke<T: Decodable>(
        _ name: String,
        body: [String: Any] = [:],
        as type: T.Type = T.self
    ) async throws -> T {
        let data = try await invokeRaw(name, body: body)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw SupabaseError.decoding
        }
    }

    func invokeRaw(_ name: String, body: [String: Any] = [:]) async throws -> Data {
        let url = baseURL.appendingPathComponent("functions/v1/\(name)")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw SupabaseError.http(-1, "") }
        if !(200..<300).contains(http.statusCode) {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw SupabaseError.http(http.statusCode, text)
        }
        return data
    }

    // MARK: Auth (email/password)

    struct AuthSession: Decodable {
        let access_token: String
        let refresh_token: String?
        let user: AuthUser?
    }

    struct AuthUser: Decodable {
        let id: String
        let email: String?
    }

    func signIn(email: String, password: String) async throws -> AuthSession {
        let url = baseURL.appendingPathComponent("auth/v1/token")
        var comps = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        comps.queryItems = [URLQueryItem(name: "grant_type", value: "password")]
        var req = URLRequest(url: comps.url!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.httpBody = try JSONSerialization.data(withJSONObject: [
            "email": email,
            "password": password,
        ])
        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw SupabaseError.message("Sign in failed")
        }
        let session = try JSONDecoder().decode(AuthSession.self, from: data)
        accessToken = session.access_token
        return session
    }

    func signUp(email: String, password: String) async throws -> AuthSession {
        let url = baseURL.appendingPathComponent("auth/v1/signup")
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.httpBody = try JSONSerialization.data(withJSONObject: [
            "email": email,
            "password": password,
        ])
        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw SupabaseError.message("Sign up failed")
        }
        let session = try JSONDecoder().decode(AuthSession.self, from: data)
        if !session.access_token.isEmpty {
            accessToken = session.access_token
        }
        return session
    }

    func signOut() {
        accessToken = nil
    }
}
