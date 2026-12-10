// Genre de l'utilisateur ; « non précisé » tant que le profil ne le dit pas.

import Foundation

enum Gender : String, Codable, CaseIterable, Sendable {
    case female = "female"
    case male = "male"
    case unspecified = "unspecified"
}
