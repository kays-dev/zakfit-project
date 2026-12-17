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
        case star = "Icon/star"
        case check = "Icon/check"
        case minus = "Icon/minus"
        // Icônes des repas (cartes de repas, étiquette du cadre)
        case sunrise = "Icon/sunrise"
        case sun = "Icon/sun"
        case moonStar = "Icon/moon-star"
        case cookie = "Icon/cookie"
        case pencil = "Icon/pencil"
        case trash = "Icon/trash-2"
        case dumbbell = "Icon/dumbbell"
        case wifiOff = "Icon/wifi-off"
        case chevronLeft = "Icon/chevron-left"
        case chevronRight = "Icon/chevron-right"
        case chevronsUpDown = "Icon/chevrons-up-down"
        case mail = "Icon/mail"
        case lock = "Icon/lock"
        case calendar = "Icon/calendar"
        case ruler = "Icon/ruler"
        case scale = "Icon/scale"
        case target = "Icon/target"
        case flame = "Icon/flame"
        case salad = "Icon/salad"
        case calendarCheck = "Icon/calendar-check"
        case timer = "Icon/timer"
        case drumstick = "Icon/drumstick"
        case wheat = "Icon/wheat"
        case droplet = "Icon/droplet"
        case circleCheck = "Icon/circle-check"
        case info = "Icon/info"
        case circleExclamationPoint = "Icon/circle-exclamation-point"
        case triangleAlert = "Icon/triangle-alert"
        // Icônes des types d'activité (puces, cartes de séance)
        case footprints = "Icon/footprints"
        case bike = "Icon/bike"
        case waves = "Icon/waves"
        case personStanding = "Icon/person-standing"
        case mountain = "Icon/mountain"
            
        var image: Image {
            
            Image(rawValue)
            
        }
        
    }
    
}
