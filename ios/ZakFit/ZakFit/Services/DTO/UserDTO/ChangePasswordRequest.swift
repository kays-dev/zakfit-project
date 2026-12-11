// Corps de PUT /main/me/password : le mot de passe actuel et le nouveau.

import Foundation

struct ChangePasswordRequest: Encodable, Equatable {
    
    let currentPassword: String
    let newPassword: String
    
}
