// Point d'entrée de l'app : injection (KeychainService → APIClient → stores) et choix du premier écran selon la session.

import SwiftUI

@main
struct ZakFitApp: App {
    
    @State private var sessionStore: SessionStore
    
    private let apiClient: APIClient
    
    init() {
        
        AppFont.registerFonts()
        
        let keychain = KeychainService()
        let sessionStore = SessionStore(keychain: keychain)
        
        apiClient = APIClient(
            baseURL: APIConfig.baseURL,
            keychain: keychain
        )
        
        // Un 401 de l'API, sur n'importe quel écran, ramène à la connexion
        apiClient.onUnauthorized = { [sessionStore] in
            
            sessionStore.expireSession()
            
        }
        
        _sessionStore = State(initialValue: sessionStore)
        
    }
    
    var body: some Scene {
        
        WindowGroup {
            
            Group {
                
                if sessionStore.isRestoring {
                    
                    LaunchScreen()
                    
                } else if sessionStore.isLoggedIn {
                    
                    MainTabScreen()
                    
                } else {
                    
                    LogInScreen(errorMessage: sessionStore.errorMessage)
                    
                }
                
            }
            .environment(sessionStore)
            .task {
                
                sessionStore.restoreSession()
                
            }
            
        }
        
    }
    
}
