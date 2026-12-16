// Couleurs du design system, rangées par famille comme dans Figma et le catalogue d'assets (clair et sombre dans chaque Color Set).

import SwiftUI

enum AppColor {
    
    // Fonds : écran, cartes, éléments surélevés, voile des modales
    enum Background {
        
        static let base = Color("Background/base")
        static let raised = Color("Background/raised")
        static let scrim = Color("Background/scrim")
        static let surface = Color("Background/surface")
        
    }
    
    // Textes
    enum Text {
        
        static let disabled = Color("Text/disabled")
        static let primary = Color("Text/primary")
        static let secondary = Color("Text/secondary")
        static let tertiary = Color("Text/tertiary")
        
    }
    
    // Filets et séparateurs
    enum Border {
        
        static let divider = Color("Border/divider")
        static let field = Color("Border/field")
        
    }
    
    // Champs de saisie et pistes des barres
    enum Field {
        
        static let fill = Color("Field/fill")
        static let track = Color("Field/track")
        
    }
    
    // Orange : l'essentiel seulement (10 % de l'écran au maximum)
    enum Accent {
        
        static let graphic = Color("Accent/graphic")
        static let on = Color("Accent/on")
        static let pressed = Color("Accent/pressed")
        static let text = Color("Accent/text")
        
    }
    
    // Vert menthe : tout ce qui touche aux aliments
    enum Food {
        
        static let base = Color("Food/base")
        static let dot = Color("Food/dot")
        static let graphic = Color("Food/graphic")
        static let softFill = Color("Food/softFill")
        static let softText = Color("Food/softText")
        static let text = Color("Food/text")
        // Puce « Aliment » choisie (verre vert)
        static let chipFill = Color("Food/chipFill")
        static let chipStroke = Color("Food/chipStroke")
        
    }
    
    // Violet lavande : tout ce qui touche aux activités
    enum Activity {
        
        static let base = Color("Activity/base")
        static let dot = Color("Activity/dot")
        static let graphic = Color("Activity/graphic")
        static let softFill = Color("Activity/softFill")
        static let softText = Color("Activity/softText")
        static let text = Color("Activity/text")
        
    }
    
    // États : bleu = validation, jaune-orangé = avertissement, rouge = danger
    enum Status {
        
        static let dangerBase = Color("Status/dangerBase")
        static let dangerSoftFill = Color("Status/dangerSoftFill")
        static let dangerSoftText = Color("Status/dangerSoftText")
        static let dangerText = Color("Status/dangerText")
        static let neutralSoftFill = Color("Status/neutralSoftFill")
        static let neutralSoftText = Color("Status/neutralSoftText")
        static let successBase = Color("Status/successBase")
        static let successSoftFill = Color("Status/successSoftFill")
        static let successSoftText = Color("Status/successSoftText")
        static let successText = Color("Status/successText")
        static let warningBase = Color("Status/warningBase")
        static let warningSoftFill = Color("Status/warningSoftFill")
        static let warningSoftText = Color("Status/warningSoftText")
        static let warningText = Color("Status/warningText")
        
    }
    
    // Sélections (puces, contrôle segmenté)
    enum Selection {
        
        static let chipOnFill = Color("Selection/chipOnFill")
        static let chipShine = Color("Selection/chipShine")
        static let chipOnStroke = Color("Selection/chipOnStroke")
        static let chipOnText = Color("Selection/chipOnText")
        static let onPillOn = Color("Selection/onPillOn")
        static let pillOn = Color("Selection/pillOn")
        static let segOnFill = Color("Selection/segOnFill")
        static let segOnStroke = Color("Selection/segOnStroke")
        
    }
    
    // Barre d'onglets
    enum Navigation {
        
        static let tabOnFill = Color("Navigation/tabOnFill")
        static let tabOnText = Color("Navigation/tabOnText")
        
    }
    
    // Couleurs propres à un composant
    enum Component {
        
        static let menuButton = Color("Component/menuButton")
        static let onMenuButton = Color("Component/onMenuButton")
        static let toastIcon = Color("Component/toastIcon")
        static let toggleKnob = Color("Component/toggleKnob")
        
    }
    
    // MARK: Verre (disque de l'anneau, reflet)
    enum Glass {
        
        static let discFill = Color("Glass/discFill")
        static let discStroke = Color("Glass/discStroke")
        // Contour blanc du point de mesure des graphiques (ChartPoint) et des surfaces en verre
        static let stroke = Color("Glass/stroke")
        static let shine = Color("Glass/shine")
        
    }
    
    // Logo de l'écran de lancement
    enum Logo {
        
        static let dots = Color("Logo/dots")
        static let grey = Color("Logo/grey")
        
    }
    
}
