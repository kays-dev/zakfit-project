// Type de sport renvoyé par l'API.

import Foundation

struct ActivityTypeResponse: Decodable, Identifiable, Hashable {
    
    let id: UUID
    let name: String
    
    // Libellé affiché, en français
    var title: String {
        
        ActivityTypeName.title(for: name)
        
    }
    
    var icon: AppImage.Icon {
        
        ActivityTypeName.icon(for: name)
        
    }
    
}
