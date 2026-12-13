// Styles de texte du design system (mêmes noms que les styles de texte Figma) et chargement des polices embarquées.

import CoreText
import SwiftUI
import UIKit

struct AppFont {
    
    let name: FontName?               // nil = SF Pro, la police du système
    let size: CGFloat
    let weight: Font.Weight
    let uppercase: Bool
    let relativeTo: Font.TextStyle
    
    let letterSpacing: CGFloat        // % de l'espacement des caractères de Figma
    
    // Police qui suit la taille de texte choisie dans les réglages de l'iPhone (Dynamic Type)
    var font: Font {
        
        guard let name else {
            
            return .system(relativeTo, design: .default).weight(weight)
            
        }
        
        return .custom(name.rawValue, size: size, relativeTo: relativeTo)
        
    }
    
    // Espacement des caractères en points (Figma le donne en % de la taille)
    var tracking: CGFloat {
        
        size * letterSpacing / 100
        
    }
    
}

// MARK: - Noms des polices importées
extension AppFont {
    
    enum FontName: String, CaseIterable {
        
        case instrumentSerif       = "InstrumentSerif-Regular"
        case instrumentSerifItalic = "InstrumentSerif-Italic"
        case dotoBold              = "Doto-Bold"
        case dotoBlack             = "Doto-Black"
        
    }
    
    // Enregistrer les polices de Resources/Fonts au lancement de l'app (pas besoin de les déclarer dans l'Info.plist)
    static func registerFonts() {
        
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        
        for url in urls {
            
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            
        }
        
    }
    
}

// MARK: - Liste des styles de texte utilisés dans l'app
extension AppFont {
    
    // MARK: - Titres (Instrument Serif, +2,5 %)
    enum Title {
        
        static let largeTitle = AppFont(name: .instrumentSerif, size: 40, weight: .regular, uppercase: false, relativeTo: .largeTitle, letterSpacing: 2.5)
        static let title1 = AppFont(name: .instrumentSerif, size: 30, weight: .regular, uppercase: false, relativeTo: .title, letterSpacing: 2.5)
        static let title2 = AppFont(name: .instrumentSerif, size: 22, weight: .regular, uppercase: false, relativeTo: .title2, letterSpacing: 2.5)
        
    }
    
    // MARK: - Chiffres et étiquettes (Doto)
    enum Number {
        
        static let numberXL = AppFont(name: .dotoBlack, size: 52, weight: .black, uppercase: false, relativeTo: .largeTitle, letterSpacing: 2)
        static let numberL = AppFont(name: .dotoBlack, size: 30, weight: .black, uppercase: false, relativeTo: .title, letterSpacing: 2)
        static let numberM = AppFont(name: .dotoBlack, size: 16, weight: .black, uppercase: false, relativeTo: .body, letterSpacing: 2)
        // Chiffre de l'anneau M (ProgressRing)
        static let ringM = AppFont(name: .dotoBlack, size: 22, weight: .black, uppercase: false, relativeTo: .title2, letterSpacing: 2)
        // Chiffre de l'anneau L (résumé du jour)
        static let ringL = AppFont(name: .dotoBlack, size: 26, weight: .black, uppercase: false, relativeTo: .title, letterSpacing: 2)
        static let label = AppFont(name: .dotoBold, size: 12, weight: .bold, uppercase: true, relativeTo: .caption, letterSpacing: 8)
        
    }
    
    // MARK: - Texte courant (SF Pro)
    enum Text {
        
        static let headline = AppFont(name: nil, size: 17, weight: .semibold, uppercase: false, relativeTo: .headline, letterSpacing: 0)
        static let body = AppFont(name: nil, size: 17, weight: .regular, uppercase: false, relativeTo: .body, letterSpacing: 0)
        static let callout = AppFont(name: nil, size: 15, weight: .semibold, uppercase: false, relativeTo: .callout, letterSpacing: 1)
        static let subhead = AppFont(name: nil, size: 13, weight: .semibold, uppercase: false, relativeTo: .subheadline, letterSpacing: 0)
        static let footnote = AppFont(name: nil, size: 13, weight: .regular, uppercase: false, relativeTo: .footnote, letterSpacing: 0)
        static let caption = AppFont(name: nil, size: 12, weight: .regular, uppercase: false, relativeTo: .caption, letterSpacing: 0)
        static let caption2 = AppFont(name: nil, size: 11, weight: .regular, uppercase: false, relativeTo: .caption2, letterSpacing: 0)
        // Initiales des jours du calendrier, axes des graphiques (Text/axis)
        static let axis = AppFont(name: nil, size: 11, weight: .medium, uppercase: false, relativeTo: .caption2, letterSpacing: 0)
        // Emoji de la fiche d'un aliment (Text/emojiL)
        static let emojiLarge = AppFont(name: nil, size: 32, weight: .regular, uppercase: false, relativeTo: .largeTitle, letterSpacing: 0)
        
    }
    
}

// MARK: - Modificateur maison : applique police, espacement et capitales d'un style
extension View {
    
    func zakfitFont(_ style: AppFont) -> some View {
        
        self
            .font(style.font)
            .tracking(style.tracking)
            .textCase(style.uppercase ? .uppercase : nil)
        
    }
    
}
