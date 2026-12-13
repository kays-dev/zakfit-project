// Apports d'une quantité d'aliment ou d'un repas : kcal et macros en grammes.

import Foundation

struct Nutrients: Decodable, Equatable {
    
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    
    static let zero = Nutrients(kcal: 0, protein: 0, carbs: 0, fat: 0)
    
    //Additionner deux apports (total du cadre)
    static func + (lhs: Nutrients, rhs: Nutrients) -> Nutrients {
        
        Nutrients(kcal: lhs.kcal + rhs.kcal, protein: lhs.protein + rhs.protein, carbs: lhs.carbs + rhs.carbs, fat: lhs.fat + rhs.fat)
        
    }
    
}

extension Nutrients {
    
    //Ramener des apports mesurés sur un poids à 100 g (étiquette « pour 30 g », poids total des ingrédients)
    func per100g(of grams: Double) -> Nutrients {
        
        let scale = grams > 0 ? 100 / grams : 0
        
        return Nutrients(kcal: kcal * scale, protein: protein * scale, carbs: carbs * scale, fat: fat * scale)
        
    }
    
    //Énergie tirée des macros : protéines × 4, glucides × 4, lipides × 9
    static func energy(protein: Double, carbs: Double, fat: Double) -> Double {
        
        protein * 4 + carbs * 4 + fat * 9
        
    }
    
}
