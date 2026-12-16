// Enregistrement des routes : routes techniques à la racine, routes de l'app sous main/ et iosapp/ (ADR-0013).

import Vapor

func routes(_ app: Application) throws {
    
    // ROUTES TECHNIQUES (RACINE) : santé et documentation (Swagger UI : /docs)
    try app.register(collection: HealthController())
    
    try app.register(collection: DocsController())
    
    
    // ROUTES COMMUNES À TOUS LES CLIENTS
    let main = app.grouped("main")
    
    // Routes publiques : inscription (F04) et estimation de l'objectif calorique de l'onboarding
    try main.register(collection: AuthController())
    
    try main.register(collection: GoalController())
    
    // Routes protégées : jeton JWT exigé (401 sans jeton, jeton invalide ou expiré)
    let protectedMain = main.grouped(JWTMiddleware())
    
    try protectedMain.register(collection: UserController())
    
    try protectedMain.register(collection: FoodController())
    try protectedMain.register(collection: ActivityController())
    try protectedMain.register(collection: MealController())
    try protectedMain.register(collection: HistoryController())
    
    
    // ROUTES PROPRES À L'APP IPHONE : réponses taillées pour un écran
    let iosApp = app.grouped("iosapp")
    
    // Routes protégées : jeton JWT exigé (401 sans jeton, jeton invalide ou expiré)
    let protectedIosApp = iosApp.grouped(JWTMiddleware())
    
    
    // Groupe encore vide : ses contrôleurs arrivent avec les écrans qui en ont besoin
    _ = protectedIosApp
    
}
