// Images du catalogue d'assets : logo de lancement et icônes Lucide (rendu « Template », teintées par la couleur du contexte).

import SwiftUI

enum AppImage {
    
    static let launchLogo = Image("LaunchLogo")
    
    // Icônes Lucide rangées dans le dossier Icon du catalogue
    enum Icon: String {
        
        case layoutGrid = "Icon/layout-grid"
        case utensils = "Icon/utensils"
        case activity = "Icon/activity"
        case chartColumn = "Icon/chart-column"
        case plus = "Icon/plus"
        case close = "Icon/x"
        case user = "Icon/user"
        case search = "Icon/search"
        case pencil = "Icon/pencil"
        case dumbbell = "Icon/dumbbell"
        case wifiOff = "Icon/wifi-off"
        
        var image: Image {
            
            Image(rawValue)
            
        }
        
    }
    
}
