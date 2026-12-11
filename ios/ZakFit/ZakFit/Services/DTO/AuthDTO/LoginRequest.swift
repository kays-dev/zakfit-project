// Corps de POST /main/auth/login.

import Foundation

struct LoginRequest: Encodable {
    
    let email: String
    let password: String
    
}
