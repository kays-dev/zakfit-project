// Enregistrement des routes : routes techniques à la racine, routes de l'app sous main/ et iosapp/ (ADR-0013).

import Vapor

func routes(_ app: Application) throws {
    
    // ROUTES TECHNIQUES (RACINE) : santé et documentation (Swagger UI : /docs)
    try app.register(collection: HealthController())
    
    try app.register(collection: DocsController())
    
    
    // ROUTES COMMUNES À TOUS LES CLIENTS : le jeton JWT y sera exigé à partir de F02
    let main = app.grouped("main")
    
    
    // ROUTES PROPRES À L'APP IPHONE : réponses taillées pour un écran
    let iosApp = app.grouped("iosapp")
    
    
    // Groupes encore vides : les contrôleurs de F02 et des tickets suivants s'y enregistrent
    _ = (main, iosApp)
    
}
