import Testing

/// Suite parente : toutes les suites qui touchent la base zakfit_test y sont rangées
/// pour s'exécuter l'une après l'autre (une seule base partagée).
@Suite("Base de test zakfit_test", .serialized)
struct DatabaseTests {}
