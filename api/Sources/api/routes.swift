import Vapor

func routes(_ app: Application) throws {
    // Routes techniques, à la racine : santé et documentation (Swagger UI : /docs).
    try app.register(collection: HealthController())
    try app.register(collection: DocsController())

    // Routes communes à tous les clients. Le jeton JWT y sera exigé à partir de F02.
    let main = app.grouped("main")

    // Routes propres à l'app iPhone (réponses taillées pour un écran).
    let iosApp = app.grouped("iosapp")

    _ = (main, iosApp)
}
