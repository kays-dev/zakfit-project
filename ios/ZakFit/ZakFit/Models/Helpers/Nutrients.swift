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
