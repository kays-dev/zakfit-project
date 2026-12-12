// Point d'entrée de l'app : injection (KeychainService → APIClient → stores) et choix du premier écran selon la session.

import SwiftUI

@main
struct ZakFitApp: App {
    
    @State private var sessionStore: SessionStore
    
    private let apiClient: APIClient
    private let goalService: GoalService
    private let profileService: ProfileService
    private let foodService: FoodService
    private let activityService: ActivityService
    private let mealService: MealService
    
    init() {
        
        AppFont.registerFonts()
        
        let keychain = KeychainService()
        
        #if DEBUG
        // Tests d'interface : session ouverte d'avance avec le jeton d'un compte de démo (jamais en Release)
        if let token = ProcessInfo.processInfo.environment["ZAKFIT_UI_TEST_TOKEN"] {
            
            try? keychain.save(token: token)
            
        }
        #endif
        
        let apiClient = APIClient(
            baseURL: APIConfig.baseURL,
            keychain: keychain
        )
        
        let sessionStore = SessionStore(
            keychain: keychain,
            service: AuthService(apiClient: apiClient, keychain: keychain)
        )
        
        // Un 401 de l'API, sur n'importe quel écran, ramène à la connexion
        apiClient.onUnauthorized = { [sessionStore] in
            
            sessionStore.expireSession()
            
        }
        
        // Keychain illisible pendant un 401 : même retour, avec son propre message
        apiClient.onSessionUnreadable = { [sessionStore] in
            
            sessionStore.closeUnreadableSession()
            
        }
        
        self.apiClient = apiClient
        goalService = GoalService(apiClient: apiClient)
        profileService = ProfileService(apiClient: apiClient)
        foodService = FoodService(apiClient: apiClient)
        activityService = ActivityService(apiClient: apiClient)
        mealService = MealService(apiClient: apiClient)
        _sessionStore = State(initialValue: sessionStore)
        
    }
    
    var body: some Scene {
        
        WindowGroup {
            
            Group {
                
                if sessionStore.isRestoring {
                    
                    LaunchScreen()
                    
                } else if sessionStore.isLoggedIn {
                    
                    MainTabScreen(profileService: profileService, goalService: goalService, foodService: foodService, activityService: activityService, mealService: mealService)
                    
                } else {
                    
                    LogInScreen(sessionStore: sessionStore, goalService: goalService)
                    
                }
                
            }
            .environment(sessionStore)
            .task {
                
                await sessionStore.restoreSession(checkingWith: profileService)
                
            }
            
        }
        
    }
    
}
