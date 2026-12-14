// Client HTTP unique de l'app : construit la requête, ajoute le token, vérifie le statut et décode la réponse.

import Foundation

final class APIClient {
    
    private let baseURL: URL
    private let keychain: any TokenStoring
    private let session: URLSession
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    
    // Appelé quand l'API refuse le token (401) : la session revient à l'écran de connexion
    var onUnauthorized: (() -> Void)?
    
    // Appelé quand un 401 arrive et que le Keychain est illisible : la session ne peut pas être vérifiée
    var onSessionUnreadable: (() -> Void)?
    
    init(baseURL: URL, keychain: any TokenStoring, session: URLSession = .shared) {
        
        self.baseURL = baseURL
        self.keychain = keychain
        self.session = session
        
        encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        
        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
    }
    
    // MARK: -- Fonction perform() -- Envoie la requête, vérifie le statut HTTP, renvoie les données brutes
    // isAuthenticated = false pour les routes publiques (inscription, connexion, estimation) : pas de token envoyé,
    // et un 401 garde le message de l'API ; sinon tout 401 veut dire session expirée
    func perform(path: String, method: HTTPMethod = .get, query: [String: String?] = [:], body: (any Encodable)? = nil, isAuthenticated: Bool = true) async throws -> Data {
        
        // Vérifie la route de base sans query params (ex: http://127.0.0.1:8080/main/meals) et la transforme en URL
        guard var components = URLComponents(url: baseURL.appending(path: path), resolvingAgainstBaseURL: false) else {
            
            throw APIError.invalidURL
            
        }
        // ---
        
        // Les valeurs nil sont ignorées : seuls les filtres actifs vont dans l'URL
        let items = query.compactMap { key, value in
            
            value.map {
                
                URLQueryItem(name: key, value: $0)
                
            }
            
        }
        
        if !items.isEmpty {
            
            components.queryItems = items
            
        }
        // ---
        
        guard let url = components.url else {
            
            throw APIError.invalidURL
            
        }
        
        // Configure la requête avec l'URL
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = method.value
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        
        // Ajoute le token s'il existe (routes protégées seulement) ; on le garde pour lire un éventuel 401
        let sentToken = isAuthenticated ? readToken() : .missing
        
        if case .found(let token) = sentToken {
            
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            
        }
        
        if let body {
            
            urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
            urlRequest.httpBody = try encoder.encode(body)
            
        }
        // ---
        
        // Envoie la requête : une API arrêtée ou un réseau absent donne une erreur lisible, jamais un plantage
        let data: Data
        let response: URLResponse
        
        do {
            
            (data, response) = try await session.data(for: urlRequest)
            
        } catch {
            
            throw APIError.unreachable
            
        }
        // ---
        
        guard let http = response as? HTTPURLResponse else {
            
            throw APIError.invalidResponse
            
        }
        
        // Route protégée refusée : on compare le token envoyé à celui de la session
        if http.statusCode == 401, isAuthenticated {
            
            switch (sentToken, readToken()) {
                
            // Même token : expiré ou falsifié, on l'oublie et on revient à la connexion
            case (.found(let sent), .found(let current)) where sent == current :
                try? keychain.deleteToken()
                onUnauthorized?()
                
            // Requête partie sans token : la session était déjà fermée, rien à faire
            case (.missing, _) :
                break
                
            // Keychain illisible : la session ne peut pas être vérifiée, retour à la connexion
            case (.unreadable, _), (_, .unreadable) :
                try? keychain.deleteToken()
                onSessionUnreadable?()
                
            // Plus de token, ou un autre : réponse en retard d'une session déjà fermée (déconnexion, suppression du compte)
            default :
                break
                
            }
            
            throw APIError.badStatus(401)
            
        }
        
        // Vérifie que le statut de la réponse ne soit pas en « échec » ; 400, 401 et 409 gardent le message de l'API (prévu en français)
        guard (200..<300).contains(http.statusCode) else {
            
            if [400, 401, 409].contains(http.statusCode), let error = try? decoder.decode(ErrorResponse.self, from: data) {
                
                // Profil incomplet : les clés connues des champs manquants (ADR-0021)
                if let keys = error.missingFields, !keys.isEmpty {
                    
                    throw APIError.incompleteProfile(ProfileField.known(keys), error.reason)
                    
                }
                
                throw APIError.rejected(http.statusCode, error.reason)
                
            }
            
            throw APIError.badStatus(http.statusCode)
            
        }
        
        return data
        
    }
    
    // MARK: -- Fonction request() -- Envoie la requête et décode la réponse JSON dans le type attendu
    func request<T: Decodable>(path: String, method: HTTPMethod = .get, query: [String: String?] = [:], body: (any Encodable)? = nil, isAuthenticated: Bool = true) async throws -> T {
        
        let data = try await perform(path: path, method: method, query: query, body: body, isAuthenticated: isAuthenticated)
        
        do {
            
            return try decoder.decode(T.self, from: data)
            
        } catch {
            
            throw APIError.decoding(error)
            
        }
        
    }
    
}

// Aides privées du client : lecture du token
private extension APIClient {
    
    // MARK: -- Fonction readToken() -- Lit le token : trouvé, absent (session fermée) ou illisible (Keychain en erreur)
    enum TokenRead {
        
        case found(String)
        case missing
        case unreadable
        
    }
    
    func readToken() -> TokenRead {
        
        do {
            
            return .found(try keychain.readToken())
            
        } catch KeychainError.notFound {
            
            return .missing
            
        } catch {
            
            return .unreadable
            
        }
        
    }
    
}
