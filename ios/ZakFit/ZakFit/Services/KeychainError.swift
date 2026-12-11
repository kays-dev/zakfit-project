// Erreurs du Keychain : token absent, illisible, ou statut d'erreur du système.

import Foundation

enum KeychainError: Error {
    
    case notFound
    case unexpectedData
    case status(OSStatus)
    
}
