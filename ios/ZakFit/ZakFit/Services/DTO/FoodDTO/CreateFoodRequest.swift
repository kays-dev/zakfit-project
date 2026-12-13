// Corps de POST /main/foods : nom, famille, valeurs pour 100 g, unités en plus de « g » et « 100 g » (une portion).

import Foundation

struct CreateFoodRequest: Encodable, Equatable {
    
    let name: String
    let foodType: String
    let kcal100g: Double
    let protein100g: Double
    let carbs100g: Double
    let fat100g: Double
    let measures: [CreateFoodMeasure]
    
}

struct CreateFoodMeasure: Encodable, Equatable {
    
    let unit: String
    let grams: Double
    
}
