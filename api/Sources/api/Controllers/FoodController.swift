// Aliments : recherche dans Ciqual et dans les aliments personnalisés de l'utilisateur du jeton (F12), création d'un aliment personnalisé (F13) ; jamais ceux des autres.

import Fluent
import Vapor

struct FoodController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PROTÉGÉES DES ALIMENTS (/main/foods, /main/food-types, /main/food-units)
        let foods = routes.grouped("foods")
        
        //GET /main/foods?q=pomme&page=1&per=20 ; /main/foods?mine=true pour « Mes aliments »
        foods.get(use: index)
        
        //POST /main/foods
        foods.post(use: create)
        
        //GET /main/foods/:foodID
        foods.get(":foodID", use: show)
        
        //GET /main/food-types
        routes.get("food-types", use: types)
        
        //GET /main/food-units
        routes.get("food-units", use: units)
        
    }
    
}

extension FoodController {
    
    //MARK: F12(rechercher un aliment) methods
    
    //Chercher par nom (2 caractères au moins, sans tenir compte des accents ni de la casse) : mes aliments d'abord, puis Ciqual, paginé
    @Sendable
    func index(req: Request) async throws -> Page<FoodResponseDTO> {
        
        let userID = try req.auth.require(UserPayload.self).id
        let mine = req.query[Bool.self, at: "mine"] ?? false
        let search = req.query[String.self, at: "q"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        // « Mes aliments » peut lister sans recherche ; sinon 2 caractères au moins
        if !mine || !search.isEmpty {
            
            guard search.count >= 2 else { throw FoodError.searchTooShort }
            
        }
        
        let query = Food.query(on: req.db)
            .with(\.$foodType)
            .with(\.$measures) { $0.with(\.$foodUnit) }
            
        if mine {
            
            query.filter(\.$user.$id == userID)
            
        } else {
            
            // Ciqual (sans créateur) ou mes aliments ; jamais ceux d'un autre utilisateur
            query.group(.or) { group in
                
                group.filter(\.$user.$id == nil)
                group.filter(\.$user.$id == userID)
                
            }
            
        }
        
        // La collation de la base ignore les accents et la casse
        if !search.isEmpty {
            
            // « % » et « _ » tapés par l'utilisateur sont cherchés tels quels
            let escaped = search.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "%", with: "\\%").replacingOccurrences(of: "_", with: "\\_")
            query.filter(\.$name, .custom("LIKE"), "%\(escaped)%")
            
        }
        
        // Mes aliments en tête (créateur renseigné), puis par nom
        let page = try await query
            .sort(\.$user.$id, .descending)
            .sort(\.$name)
            .paginate(for: req)
            
        return try page.map { try $0.toDTO(for: userID) }
        
    }
    
    //MARK: F13(créer un aliment personnalisé) methods
    
    //Lister les familles d'aliments (liste fixe), par nom
    @Sendable
    func types(req: Request) async throws -> [FoodListItemResponseDTO] {
        
        try await FoodType.query(on: req.db)
            .sort(\.$name)
            .all()
            .map { try $0.toDTO() }
            
    }
    
    //Lister les unités (liste fixe), par nom
    @Sendable
    func units(req: Request) async throws -> [FoodListItemResponseDTO] {
        
        try await FoodUnit.query(on: req.db)
            .sort(\.$name)
            .all()
            .map { try $0.toDTO() }
            
    }
    
    //Créer un aliment personnalisé au nom de l'utilisateur du jeton : « g » et « 100 g » d'office, plus les unités choisies
    @Sendable
    func create(req: Request) async throws -> Response {
        
        // L'utilisateur vient toujours du jeton : un identifiant glissé dans le corps est ignoré
        let userID = try req.auth.require(UserPayload.self).id
        
        try CreateFoodDTO.validate(content: req)
        let dto = try req.content.decode(CreateFoodDTO.self).rounded
        try dto.validateRules()
        
        guard let type = try await FoodType.query(on: req.db).filter(\.$name == dto.foodType).first() else {
            
            throw FoodError.unknownFoodType
            
        }
        
        // Unités d'office puis unités choisies : toutes doivent exister dans la liste fixe
        let measures = CreateFoodDTO.defaultMeasures + (dto.measures ?? []).map { ($0.unit, $0.grams) }
        let units = try await FoodUnit.query(on: req.db).filter(\.$name ~~ measures.map(\.unit)).all()
        
        let unitWeights = try measures.map { measure in
            
            guard let unit = units.first(where: { $0.name == measure.unit }) else { throw FoodError.invalidMeasures }
            
            return (unitID: try unit.requireID(), grams: measure.grams)
            
        }
        
        // Nom unique pour chaque créateur (un autre utilisateur peut le reprendre)
        let taken = try await Food.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$name == dto.trimmedName)
            .count() > 0
            
        guard !taken else { throw FoodError.takenName }
        
        let food = Food()
        food.$user.id = userID
        food.$foodType.id = try type.requireID()
        food.name = dto.trimmedName
        food.kcal100g = dto.kcal100g
        food.protein100g = dto.protein100g
        food.carbs100g = dto.carbs100g
        food.fat100g = dto.fat100g
        food.source = .custom
        
        // Tout ou rien : l'aliment et ses mesures
        do {
            
            try await req.db.transaction { db in
                
                try await food.save(on: db)
                
                for (unitID, grams) in unitWeights {
                    
                    let measure = FoodMeasure()
                    measure.$food.id = try food.requireID()
                    measure.$foodUnit.id = unitID
                    measure.gramsPerUnit = grams
                    try await measure.save(on: db)
                    
                }
                
            }
            
        } catch let error as any DatabaseError where error.isConstraintFailure {
            
            // Deux créations identiques au même moment : la contrainte UNIQUE de la base tranche
            throw FoodError.takenName
            
        }
        
        // Relire l'aliment avec sa famille et ses mesures, au format de la recherche
        let created = try await Food.query(on: req.db)
            .filter(\.$id == food.requireID())
            .with(\.$foodType)
            .with(\.$measures) { $0.with(\.$foodUnit) }
            .first()
            
        guard let created else { throw Abort(.internalServerError) }
        
        return try await created.toDTO(for: userID).encodeResponse(status: .created, for: req)
        
    }
    
}

extension FoodController {
    
    //MARK: F15(modifier un repas) methods
    
    //Fiche d'un aliment et de ses mesures (changer l'unité d'une ligne de repas) : Ciqual ou à moi ; celui d'un autre est introuvable
    @Sendable
    func show(req: Request) async throws -> FoodResponseDTO {
        
        let userID = try req.auth.require(UserPayload.self).id
        
        guard let foodID = req.parameters.get("foodID", as: UUID.self) else { throw FoodError.notFound }
        
        let food = try await Food.query(on: req.db)
            .filter(\.$id == foodID)
            .with(\.$foodType)
            .with(\.$measures) { $0.with(\.$foodUnit) }
            .first()
            
        guard let food, food.$user.id == nil || food.$user.id == userID else {
            
            throw FoodError.notFound
            
        }
        
        return try food.toDTO(for: userID)
        
    }
    
}
