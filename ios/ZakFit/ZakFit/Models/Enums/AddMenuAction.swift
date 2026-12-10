// Actions du menu « + » : chacune ouvre une modale (écrans livrés avec F12, F13 et F17).

import Foundation

enum AddMenuAction: String, CaseIterable, Identifiable {
    
    case searchFood
    case createFood
    case addActivity
    
    var id: String { rawValue }
    
    var title: String {
        
        switch self {
            
        case .searchFood : "Rechercher un aliment"
        case .createFood : "Créer un aliment"
        case .addActivity : "Ajouter une activité"
            
        }
        
    }
    
    var icon: AppImage.Icon {
        
        switch self {
            
        case .searchFood : .search
        case .createFood : .pencil
        case .addActivity : .dumbbell
            
        }
        
    }
    
}
