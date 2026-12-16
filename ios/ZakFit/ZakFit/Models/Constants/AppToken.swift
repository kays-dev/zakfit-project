// Espacements, rayons et tailles du design system : des primitives (multiples de 4), puis des noms sémantiques.

import SwiftUI

enum AppToken {
    
    // MARK: - Scale
    enum Scale {
        
        static let primitive0: CGFloat = 0
        static let primitive1: CGFloat = 1
        static let primitive2: CGFloat = 2
        // Trait des courbes de l'Historique (Figma)
        static let primitive3: CGFloat = 3
        static let primitive4: CGFloat = 4
        // Calendrier (Figma) : cercle du jour choisi (1,5), points des jours (5)
        static let primitiveOneAndHalf: CGFloat = 1.5
        static let primitive5: CGFloat = 5
        static let primitive8: CGFloat = 8
        // Trait de l'anneau (composant ProgressRing de Figma)
        static let primitive10: CGFloat = 10
        static let primitive12: CGFloat = 12
        // Point de mesure des graphiques (composant ChartPoint de Figma)
        static let primitive14: CGFloat = 14
        static let primitive16: CGFloat = 16
        static let primitive20: CGFloat = 20
        static let primitive24: CGFloat = 24
        static let primitive28: CGFloat = 28
        // Barre des minutes de l'Historique (Figma)
        static let primitive30: CGFloat = 30
        static let primitive32: CGFloat = 32
        static let primitive40: CGFloat = 40
        static let primitive44: CGFloat = 44
        static let primitive48: CGFloat = 48
        static let primitive56: CGFloat = 56
        // Anneau M de Figma : disque en verre (88) et anneau (118)
        static let primitive88: CGFloat = 88
        static let primitive118: CGFloat = 118
        static let primitive120: CGFloat = 120
        // Graphique de la carte de la semaine (Activités)
        static let primitive128: CGFloat = 128
        // Anneau L de Figma (résumé du jour) : disque en verre (110) et anneau (140)
        static let primitive110: CGFloat = 110
        static let primitive140: CGFloat = 140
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
        // Cercle du jour choisi dans le calendrier
        static let dayRing = Scale.primitiveOneAndHalf
        // Courbes et objectifs des graphiques de l'Historique : trait de la courbe (3), pointillés de l'objectif (1,5)
        static let chartLine = Scale.primitive3
        static let goalLine = Scale.primitiveOneAndHalf
        
    }
    
    // MARK: Size (cibles tactiles, icônes, logo, barre d'onglets)
    // Icônes : multiples de 4, 16 pt au minimum (16, 20, 24, 32)
    enum Size {

        // Petites icônes (macros, coche du badge, croix d'un champ)
        static let iconMini = Scale.primitive16
        static let iconSmall = Scale.primitive20
        static let icon = Scale.primitive24
        static let iconLarge = Scale.primitive32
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
        // Anneau L (résumé du jour) : taille, disque
        static let ringL = Scale.primitive140
        static let ringLDisc = Scale.primitive110
        // Tube des macros (MacroBar)
        static let macroBar = Scale.primitive10
        // Pastille d'icône (IconChip) : devant un titre de repas, et en grand dans un état vide
        static let iconChip = Scale.primitive32
        static let iconChipLarge = Scale.primitive48
        // Jour du calendrier (DayItem) : largeur de la case, points repas et activité, pastilles de la légende
        static let dayItem = Scale.primitive44
        // Jour de la bande des jours du Résumé
        static let dayStripItem = Scale.primitive40
        static let dayDot = Scale.primitive5
        static let legendDot = Scale.primitive10
        // Graphique « Activité par jour » : minutes, barre de 80 pt au plus, initiale
        static let weekChart = Scale.primitive128
        // Graphiques de l'Historique : zone des courbes et des barres (140 pt), point de mesure (14 pt), barre (30 pt), anneau des séances (140 pt)
        static let historyChart = Scale.primitive140
        static let chartPoint = Scale.primitive14
        static let chartBar = Scale.primitive30
        static let donut = Scale.primitive140
        
    }
    
    // MARK: Opacity (états des composants)
    enum Opacity {
        
        // Champ désactivé : opacité du calque dans le composant TextField de Figma (état « Désactivé »)
        static let disabled: Double = 0.55
        // Barres des jours passés du graphique de la semaine (maquette Activités)
        static let past: Double = 0.6
        // Barres des jours non touchés quand un jour est mis en avant (maquette Historique, day-selected)
        static let dimmed: Double = 0.4
        // Halo du point de mesure (ChartPoint) et haut du dégradé sous les courbes (maquette Historique)
        static let halo: Double = 0.3
        // Parts de l'anneau des séances, de la plus longue à la plus courte : 100 %, 75 %, 50 %, 30 % (maquette Historique)
        static let slice2: Double = 0.75
        static let slice3: Double = 0.5
        static let slice4: Double = 0.3
        
    }
    
    // MARK: Animation (durées du design system, en secondes)
    enum Animation {
        
        static let fast = 0.15
        static let base = 0.25
        static let slow = 0.4
        
    }
    
}
