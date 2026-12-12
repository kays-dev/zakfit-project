// Repas renvoyé après un ajout : ses lignes (aliment, unité, quantité, apports) et ses totaux.

import Fluent
import Vapor

// Apports d'une quantité d'aliment, ou d'un repas entier
struct NutrientsDTO: Content {
    
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    
    static let zero = NutrientsDTO(kcal: 0, protein: 0, carbs: 0, fat: 0)
    
    //Additionner deux apports (total du repas)
    static func + (lhs: NutrientsDTO, rhs: NutrientsDTO) -> NutrientsDTO {
        
        NutrientsDTO(kcal: lhs.kcal + rhs.kcal, protein: lhs.protein + rhs.protein, carbs: lhs.carbs + rhs.carbs, fat: lhs.fat + rhs.fat)
        
    }
    
    //Arrondir à une décimale pour l'affichage
    var rounded: NutrientsDTO {
        
        NutrientsDTO(kcal: Self.round(kcal), protein: Self.round(protein), carbs: Self.round(carbs), fat: Self.round(fat))
        
    }
    
    private static func round(_ value: Double) -> Double {
        
        (value * 10).rounded() / 10
        
    }
    
}

struct MealItemResponseDTO: Content {
    
    var foodMeasureId: UUID
    var foodId: UUID
    var foodName: String
    var unit: String
    var gramsPerUnit: Double
    var quantity: Double
    var nutrients: NutrientsDTO
    
}

struct MealResponseDTO: Content {
    
    var id: UUID
    var mealType: String
    var date: Date
    var items: [MealItemResponseDTO]
    var total: NutrientsDTO
    
}

extension Food {
    
    // Apport d'un poids en grammes : valeur pour 100 g × grammes / 100
    func nutrients(forGrams grams: Double) -> NutrientsDTO {
        
        NutrientsDTO(kcal: kcal100g * grams / 100, protein: protein100g * grams / 100, carbs: carbs100g * grams / 100, fat: fat100g * grams / 100)
        
    }
    
}

extension MealItem {
    
    // Ligne avec sa mesure chargée (aliment et unité) : apport = valeur pour 100 g × quantité × grammes par unité / 100
    func toDTO(measure: FoodMeasure) throws -> MealItemResponseDTO {
        
        MealItemResponseDTO(
            foodMeasureId: try measure.requireID(),
            foodId: try measure.food.requireID(),
            foodName: measure.food.name,
            unit: measure.foodUnit.name,
            gramsPerUnit: measure.gramsPerUnit,
            quantity: quantity,
            nutrients: measure.food.nutrients(forGrams: quantity * measure.gramsPerUnit).rounded
        )
        
    }
    
}

extension Meal {
    
    // Repas, ses lignes (mesures chargées) et le total des apports
    func toDTO(type: MealType, items: [MealItem], measures: [FoodMeasure]) throws -> MealResponseDTO {
        
        let lines = try items.compactMap { item -> (MealItemResponseDTO, NutrientsDTO)? in
            
            guard let measure = measures.first(where: { $0.id == item.id?.$foodMeasure.id }) else { return nil }
            
            return (try item.toDTO(measure: measure), measure.food.nutrients(forGrams: item.quantity * measure.gramsPerUnit))
            
        }
        
        return MealResponseDTO(
            id: try requireID(),
            mealType: type.name,
            date: date,
            items: lines.map(\.0).sorted { $0.foodName < $1.foodName },
            total: lines.map(\.1).reduce(.zero, +).rounded
        )
        
    }
    
}
