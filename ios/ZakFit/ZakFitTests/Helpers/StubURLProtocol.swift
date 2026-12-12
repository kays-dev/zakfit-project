// Faux réseau pour les tests : chaque requête reçoit la réponse (ou l'erreur) préparée par le test.

import Foundation

nonisolated final class StubURLProtocol: URLProtocol {
    
    // Réponse préparée : un statut HTTP, ou une erreur réseau
    nonisolated(unsafe) static var result: Result<Int, any Error> = .success(200)
    
    // Corps de la réponse préparée
    nonisolated(unsafe) static var body = Data("{}".utf8)
    
    // Dernière requête reçue, pour vérifier ses en-têtes
    nonisolated(unsafe) static var lastRequest: URLRequest?
    
    // Action jouée pendant que la requête est « en route » (ex. déconnexion avant la réponse)
    nonisolated(unsafe) static var whileLoading: (() -> Void)?
    
    //Créer une URLSession qui passe par ce faux réseau
    static func makeSession() -> URLSession {
        
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        
        return URLSession(configuration: configuration)
        
    }
    
    override class func canInit(with request: URLRequest) -> Bool { true }
    
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    
    override func startLoading() {
        
        StubURLProtocol.lastRequest = request
        StubURLProtocol.whileLoading?()
        
        switch StubURLProtocol.result {
            
        case .success(let status):
            
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: StubURLProtocol.body)
            client?.urlProtocolDidFinishLoading(self)
            
        case .failure(let error):
            
            client?.urlProtocol(self, didFailWithError: error)
            
        }
        
    }
    
    override func stopLoading() { }
    
}
