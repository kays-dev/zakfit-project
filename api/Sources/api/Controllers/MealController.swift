// Repas : types de repas et ajout d'un aliment au repas du jour (F14) ; toujours pour l'utilisateur du jeton.

import Fluent
import Vapor

struct MealController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PROTÉGÉES DES REPAS (/main/meal-types, /main/meals)
        //GET /main/meal-types
        routes.get("meal-types", use: types)
        
        let meals = routes.grouped("meals")
        
        //POST /main/meals/items
        meals.post("items", use: addItem)
        
    }
    
}

extension MealController {
    
    //MARK: F14(ajouter un repas) methods
    
    //Lister les types de repas (liste fixe), dans l'ordre de la journée
    @Sendable
    func types(req: Request) async throws -> [MealTypeResponseDTO] {
        
        try await MealType.query(on: req.db)
            .sort(\.$mealOrder)
            .all()
            .map { try $0.toDTO() }
        
    }
    
    //Ajouter un aliment au repas du type et du jour : le repas est créé au besoin, la même mesure additionne les quantités (ADR-0010)
    @Sendable
    func addItem(req: Request) async throws -> Response {
        
        let userID = try req.auth.require(UserPayload.self).id
        
        // Corps illisible ou incomplet : même message générique que les valeurs hors bornes
        guard let dto = try? req.content.decode(AddMealItemDTO.self) else {
            
            throw MealError.invalidData
            
        }
        
        let (day, quantity) = try dto.validate()
        
        guard let type = try await MealType.query(on: req.db).filter(\.$name == dto.mealType).first() else {
            
            throw MealError.invalidData
            
        }
        
        // Mesure d'un aliment Ciqual ou d'un aliment de l'utilisateur ; celui d'un autre est introuvable
        guard let measure = try await FoodMeasure.query(on: req.db)
            .filter(\.$id == dto.foodMeasureId)
            .with(\.$food)
            .first(),
              measure.food.$user.id == nil || measure.food.$user.id == userID else {
            
            throw MealError.foodNotFound
            
        }
        
        let typeID = try type.requireID()
        let measureID = try measure.requireID()
        
        let meal = try await req.db.transaction { db in
            
            // Le repas du type et du jour, sinon un nouveau
            let meal = try await Meal.query(on: db)
                .filter(\.$user.$id == userID)
                .filter(\.$mealType.$id == typeID)
                .filter(\.$date == day)
                .first() ?? Meal()
            
            if meal.id == nil {
                
                meal.$user.id = userID
                meal.$mealType.id = typeID
                meal.date = day
                try await meal.save(on: db)
                
            }
            
            let mealID = try meal.requireID()
            
            // Même mesure déjà dans le repas : les quantités s'additionnent
            if let item = try await MealItem.query(on: db)
                .filter(\.$id.$meal.$id == mealID)
                .filter(\.$id.$foodMeasure.$id == measureID)
                .first() {
                
                item.quantity += quantity
                
                guard item.quantity <= AddMealItemDTO.maxQuantity else { throw MealError.invalidData }
                
                try await item.update(on: db)
                
            } else {
                
                let item = MealItem()
                item.$id.$meal.id = mealID
                item.$id.$foodMeasure.id = measureID
                item.quantity = quantity
                try await item.create(on: db)
                
            }
            
            return meal
            
        }
        
        return try await mealResponse(meal, type: type, on: req.db).encodeResponse(status: .created, for: req)
        
    }
    
}

extension MealController {
    
    //MARK: F14(ajouter un repas) helpers
    
    //Relire le repas avec ses lignes, leurs aliments et leurs unités
    private func mealResponse(_ meal: Meal, type: MealType, on db: any Database) async throws -> MealResponseDTO {
        
        let items = try await MealItem.query(on: db)
            .filter(\.$id.$meal.$id == meal.requireID())
            .all()
        
        let measures = try await FoodMeasure.query(on: db)
            .filter(\.$id ~~ items.compactMap { $0.id?.$foodMeasure.id })
            .with(\.$food)
            .with(\.$foodUnit)
            .all()
        
        return try meal.toDTO(type: type, items: items, measures: measures)
        
    }
    
}
