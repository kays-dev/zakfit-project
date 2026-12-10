/// Erreur de démarrage : nomme le réglage, jamais sa valeur.
enum SettingsError: Error, Equatable, CustomStringConvertible {
    case missing(String)

    var description: String {
        switch self {
        case .missing(let key):
            "Réglage manquant : \(key). Ajoute-le dans api/.env (modèle : api/.env.example)."
        }
    }
}
