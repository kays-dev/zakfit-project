/// Genre de l'utilisateur ; « non précisé » tant que le profil ne le dit pas.
enum Gender: String, Codable, CaseIterable, Sendable {
    case female, male, unspecified
}
