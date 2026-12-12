// Unité prévue pour un aliment, avec son poids (choix de la quantité sur la fiche).

import Foundation

struct FoodMeasureResponse: Decodable, Identifiable, Hashable {
    
    let id: UUID
    let unit: String
    let grams: Double
    
    // Grammes : la quantité se compte en grammes, pas en portions
    var isGrams: Bool {
        
        unit == "g"
        
    }
    
    // Grammes, ml, cl : la quantité se compte par 10 (boutons − et +)
    var countsByTen: Bool {
        
        ["g", "ml", "cl"].contains(unit)
        
    }
    
    // Menu des unités : « g », « pièce (60 g) »
    var title: String {
        
        isGrams ? "g" : "\(FoodUnitName.title(for: unit)) (\(Self.format(grams)) g)"
        
    }
    
    //Portion lisible : « 150 g », « 2 pièces (120 g) »
    func portionText(quantity: Double) -> String {
        
        guard !isGrams else { return "\(Self.format(quantity)) g" }
        
        return "\(Self.format(quantity)) \(FoodUnitName.title(for: unit, quantity: quantity)) (\(Self.format(quantity * grams)) g)"
        
    }
    
    //Nombre sans décimale inutile : « 2 », « 1,5 »
    static func format(_ value: Double) -> String {
        
        value.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "fr_FR")))
        
    }
    
}
