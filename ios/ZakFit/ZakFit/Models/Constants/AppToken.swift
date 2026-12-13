// Espacements, rayons et tailles du design system : des primitives (multiples de 4), puis des noms sémantiques.

import SwiftUI

enum AppToken {
    
    // MARK: - Scale
    enum Scale {
        
        static let primitive0: CGFloat = 0
        static let primitive1: CGFloat = 1
        static let primitive2: CGFloat = 2
        static let primitive4: CGFloat = 4
        static let primitive8: CGFloat = 8
        // Trait de l'anneau (composant ProgressRing de Figma)
        static let primitive10: CGFloat = 10
        static let primitive12: CGFloat = 12
        static let primitive16: CGFloat = 16
        static let primitive20: CGFloat = 20
        static let primitive24: CGFloat = 24
        static let primitive32: CGFloat = 32
        static let primitive40: CGFloat = 40
        static let primitive44: CGFloat = 44
        static let primitive48: CGFloat = 48
        static let primitive56: CGFloat = 56
        // Anneau M de Figma : disque en verre (88) et anneau (118)
        static let primitive88: CGFloat = 88
        static let primitive118: CGFloat = 118
        static let primitive120: CGFloat = 120
        static let primitive240: CGFloat = 240
        static let primitiveFull: CGFloat = 999
        
    }
    
}

extension AppToken {
    
    // MARK: Spacing (mêmes noms que Figma : 3xs → xs3, 2xl → xl2…)
    enum Spacing {
        
        static let none = Scale.primitive0
        static let xs3 = Scale.primitive4
        static let xs2 = Scale.primitive8
        static let xs = Scale.primitive8
        static let s = Scale.primitive12
        static let m = Scale.primitive12
        static let l = Scale.primitive16
        static let xl = Scale.primitive16
        static let xl2 = Scale.primitive20
        static let xl3 = Scale.primitive20
        static let xl4 = Scale.primitive24
        static let xl5 = Scale.primitive32
        
    }
    
    // MARK: Radius
    enum Radius {
        
        static let none = Scale.primitive0
        static let xs = Scale.primitive8
        static let s = Scale.primitive12
        static let m = Scale.primitive16
        static let field = Scale.primitive16
        static let l = Scale.primitive20
        static let card = Scale.primitive24
        static let full = Scale.primitiveFull
        
    }
    
    // MARK: Border
    enum Border {
        
        static let none = Scale.primitive0
        static let thin = Scale.primitive1
        static let medium = Scale.primitive2
        
    }
    
    // MARK: Size (cibles tactiles, icônes, logo, barre d'onglets)
    // Icônes : multiples de 4, 16 pt au minimum (16, 20, 24)
    enum Size {

        // Petites icônes (macros, coche du badge, croix d'un champ)
        static let iconMini = Scale.primitive16
        static let iconSmall = Scale.primitive20
        static let icon = Scale.primitive24
        // Tuile d'emoji d'un aliment choisi (FoodResult)
        static let emojiTile = Scale.primitive40
        static let touchTarget = Scale.primitive44
        static let menuButton = Scale.primitive56
        static let field = Scale.primitive48
        static let tabBar = Scale.primitive56
        static let logoSmall = Scale.primitive120
        static let logoLarge = Scale.primitive240
        // Anneau M (ProgressRing) : taille, disque, trait
        static let ringM = Scale.primitive118
        static let ringMDisc = Scale.primitive88
        static let ringStroke = Scale.primitive10
        
    }
    
    // MARK: Opacity (états des composants)
    enum Opacity {
        
        // Champ désactivé : opacité du calque dans le composant TextField de Figma (état « Désactivé »)
        static let disabled: Double = 0.55
        
    }
    
    // MARK: Animation (durées du design system, en secondes)
    enum Animation {
        
        static let fast = 0.15
        static let base = 0.25
        static let slow = 0.4
        
    }
    
}
