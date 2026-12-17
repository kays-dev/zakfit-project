// Repas : types de repas, ajout d'un aliment au repas du jour (F14), repas d'une journée (F16), modification et suppression (F15) ; toujours pour l'utilisateur du jeton.

import Fluent
import SQLKit
import Vapor

struct MealController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PROTÉGÉES DES REPAS (/main/meal-types, /main/meals)
        //GET /main/meal-types
        routes.get("meal-types", use: types)
        
        let meals = routes.grouped("meals")
        
        //GET /main/meals?date=&tz=&mealType=&minKcal=
        meals.get(use: day)
        
        //GET /main/meals/calendar?month=&tz=
        meals.get("calendar", use: calendar)
        
        //POST /main/meals/items
        meals.post("items", use: addItem)
        
        //DELETE /main/meals/:mealID
        meals.delete(":mealID", use: deleteMeal)
        
        //PATCH /main/meals/:mealID/items/:foodMeasureID
        meals.patch(":mealID", "items", ":foodMeasureID", use: editItem)
        
        //DELETE /main/meals/:mealID/items/:foodMeasureID
        meals.delete(":mealID", "items", ":foodMeasureID", use: removeItem)
        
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
            
            // Le repas du type et du jour (toute la journée, B08), sinon un nouveau
            let (dayStart, dayEnd) = GoalDay.mealDayRange(day)
            let meal = try await Meal.query(on: db)
                .filter(\.$user.$id == userID)
                .filter(\.$mealType.$id == typeID)
                .filter(\.$date >= dayStart)
                .filter(\.$date < dayEnd)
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
    
    //MARK: F15(modifier un repas) methods
    
    //Changer la quantité, l'unité ou le repas d'une ligne (F35 : repas du même type le même jour, créé au besoin) ;
    //la même mesure déjà dans le repas d'arrivée fusionne les deux lignes (quantités additionnées) ; un repas de départ vidé est supprimé
    @Sendable
    func editItem(req: Request) async throws -> MealResponseDTO {
        
        let userID = try req.auth.require(UserPayload.self).id
        let (meal, item) = try await ownedItem(req: req, userID: userID)
        
        // Corps illisible ou incomplet : même message générique que les valeurs hors bornes
        guard let dto = try? req.content.decode(EditMealItemDTO.self) else {
            
            throw MealError.invalidData
            
        }
        
        let quantity = try dto.validate()
        let mealID = try meal.requireID()
        let oldMeasureID = try item.requireID().$foodMeasure.id
        let newMeasureID = dto.foodMeasureId ?? oldMeasureID
        
        // Nouveau repas : un type de la liste, sinon saisie invalide
        var targetType = meal.mealType
        
        if let name = dto.mealType, name != meal.mealType.name {
            
            guard let type = try await MealType.query(on: req.db).filter(\.$name == name).first() else {
                
                throw MealError.invalidData
                
            }
            
            targetType = type
            
        }
        
        let targetTypeID = try targetType.requireID()
        let isMoved = targetTypeID != meal.$mealType.id
        
        // Nouvelle unité : une mesure du même aliment, sinon introuvable
        if newMeasureID != oldMeasureID {
            
            let measures = try await FoodMeasure.query(on: req.db)
                .filter(\.$id ~~ [oldMeasureID, newMeasureID])
                .all()
                
            guard let old = measures.first(where: { $0.id == oldMeasureID }),
                  let new = measures.first(where: { $0.id == newMeasureID }),
                  old.$food.id == new.$food.id else {
                
                throw MealError.foodNotFound
                
            }
            
        }
        
        let target = try await req.db.transaction { db -> Meal in
            
            // Même repas, même unité : seule la quantité change
            guard newMeasureID != oldMeasureID || isMoved else {
                
                item.quantity = quantity
                try await item.update(on: db)
                
                return meal
                
            }
            
            // Repas d'arrivée : celui de départ, ou celui du type choisi le même jour (créé au besoin)
            let target: Meal
            
            if isMoved {
                
                // Toute la journée du repas de départ (B08) ; un nouveau repas est enregistré à minuit UTC
                let (dayStart, dayEnd) = GoalDay.mealDayRange(meal.date)
                target = try await Meal.query(on: db)
                    .filter(\.$user.$id == userID)
                    .filter(\.$mealType.$id == targetTypeID)
                    .filter(\.$date >= dayStart)
                    .filter(\.$date < dayEnd)
                    .first() ?? Meal()
                    
                if target.id == nil {
                    
                    target.$user.id = userID
                    target.$mealType.id = targetTypeID
                    target.date = dayStart
                    try await target.save(on: db)
                    
                }
                
            } else {
                
                target = meal
                
            }
            
            let targetID = try target.requireID()
            
            // La ligne change de clé (repas, mesure) : l'ancienne part, la nouvelle la remplace ou s'additionne
            try await MealItem.query(on: db)
                .filter(\.$id.$meal.$id == mealID)
                .filter(\.$id.$foodMeasure.$id == oldMeasureID)
                .delete()
                
            if let existing = try await MealItem.query(on: db)
                .filter(\.$id.$meal.$id == targetID)
                .filter(\.$id.$foodMeasure.$id == newMeasureID)
                .first() {
                
                existing.quantity += quantity
                
                guard existing.quantity <= AddMealItemDTO.maxQuantity else { throw MealError.invalidData }
                
                try await existing.update(on: db)
                
            } else {
                
                let line = MealItem()
                line.$id.$meal.id = targetID
                line.$id.$foodMeasure.id = newMeasureID
                line.quantity = quantity
                try await line.create(on: db)
                
            }
            
            // Repas de départ vidé par le déplacement : supprimé
            if isMoved, try await MealItem.query(on: db).filter(\.$id.$meal.$id == mealID).count() == 0 {
                
                try await meal.delete(on: db)
                
            }
            
            return target
            
        }
        
        return try await mealResponse(target, type: targetType, on: req.db)
        
    }
    
    //Retirer une ligne : le repas mis à jour, ou 204 si c'était sa dernière ligne (le repas vide est supprimé)
    @Sendable
    func removeItem(req: Request) async throws -> Response {
        
        let userID = try req.auth.require(UserPayload.self).id
        let (meal, item) = try await ownedItem(req: req, userID: userID)
        let mealID = try meal.requireID()
        let measureID = try item.requireID().$foodMeasure.id
        
        let isEmpty = try await req.db.transaction { db in
            
            try await MealItem.query(on: db)
                .filter(\.$id.$meal.$id == mealID)
                .filter(\.$id.$foodMeasure.$id == measureID)
                .delete()
                
            guard try await MealItem.query(on: db).filter(\.$id.$meal.$id == mealID).count() == 0 else { return false }
            
            try await meal.delete(on: db)
            
            return true
            
        }
        
        if isEmpty { return Response(status: .noContent) }
        
        return try await mealResponse(meal, type: meal.mealType, on: req.db).encodeResponse(for: req)
        
    }
    
    //Supprimer un repas et ses lignes (suppression en cascade dans la base)
    @Sendable
    func deleteMeal(req: Request) async throws -> HTTPStatus {
        
        let userID = try req.auth.require(UserPayload.self).id
        let meal = try await ownedMeal(req: req, userID: userID)
        
        try await meal.delete(on: req.db)
        
        return .noContent
        
    }
    
}

extension MealController {
    
    //MARK: F16(consulter les repas du jour) methods
    
    //Repas d'une journée : les filtres réduisent la liste, les totaux, les kcal brûlées et le restant comptent toute la journée
    @Sendable
    func day(req: Request) async throws -> DayMealsResponseDTO {
        
        let userID = try req.auth.require(UserPayload.self).id
        
        guard let query = try? req.query.decode(DayMealsQueryDTO.self) else {
            
            throw MealError.invalidQuery("Paramètres de la journée invalides")
            
        }
        
        let (day, start, end, minKcal) = try query.validate()
        
        if let name = query.mealType, try await MealType.query(on: req.db).filter(\.$name == name).first() == nil {
            
            throw MealError.invalidQuery("Type de repas à choisir dans la liste")
            
        }
        
        let meals = try await dayMeals(userID: userID, day: day, on: req.db)
        let total = meals.map(\.total).reduce(.zero, +).rounded
        let burned = try await burnedKcal(userID: userID, from: start, to: end, on: req.db)
        
        // Objectif du jour : le dernier dont la date de début est antérieure ou égale
        let goal = try await Goal.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$startDate <= day)
            .sort(\.$startDate, .descending)
            .first()
            
        let filtered = meals.filter { meal in
            
            (query.mealType.map { meal.mealType == $0 } ?? true) && (minKcal.map { meal.total.kcal > $0 } ?? true)
            
        }
        
        return DayMealsResponseDTO(
            date: day,
            meals: filtered,
            total: total,
            burnedKcal: burned,
            goal: goal?.toDayDTO(),
            remainingKcal: goal.map { ((Double($0.dailyCalories) - total.kcal + Double(burned)) * 10).rounded() / 10 }
        )
        
    }
    
}

extension MealController {
    
    //Jours notés d'un mois (points du calendrier) : un repas avec au moins un aliment, une activité ce jour-là dans le fuseau de l'iPhone
    @Sendable
    func calendar(req: Request) async throws -> [CalendarDayResponseDTO] {
        
        let userID = try req.auth.require(UserPayload.self).id
        
        guard let query = try? req.query.decode(CalendarQueryDTO.self) else {
            
            throw MealError.invalidQuery("Mois au format AAAA-MM")
            
        }
        
        let (utcStart, utcEnd, localStart, localEnd, phoneCalendar) = try query.validate()
        
        let meals = try await Meal.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$date >= utcStart)
            .filter(\.$date < utcEnd)
            .all()
            
        // Repas vidés de leurs aliments : pas de point
        let filledMealIDs = meals.isEmpty ? [] : Set(try await MealItem.query(on: req.db)
            .filter(\.$id.$meal.$id ~~ meals.compactMap(\.id))
            .all()
            .compactMap { $0.id?.$meal.id })
            
        let activities = try await Activity.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$performedAt >= localStart)
            .filter(\.$performedAt < localEnd)
            .all()
            
        // Les repas sont au jour de l'iPhone (minuit UTC, ou une heure de ce jour) ; les activités à leur heure, ramenée au jour dans le fuseau de l'iPhone
        let filledMeals = meals.filter { $0.id.map(filledMealIDs.contains) ?? false }
        let mealDays = Set(filledMeals.map { GoalDay.text(from: $0.date, in: GoalDay.utcCalendar) })
        let activityDays = Set(activities.map { GoalDay.text(from: $0.performedAt, in: phoneCalendar) })
        
        return mealDays.union(activityDays).sorted().map { day in
            
            CalendarDayResponseDTO(date: day, hasMeals: mealDays.contains(day), hasActivity: activityDays.contains(day))
            
        }
        
    }
    
}

extension MealController {
    
    //MARK: F16(consulter les repas du jour) helpers
    
    //Repas du jour avec leurs lignes, dans l'ordre de la journée (petit-déjeuner d'abord)
    private func dayMeals(userID: UUID, day: Date, on db: any Database) async throws -> [MealResponseDTO] {
        
        // Toute la journée (B08) : un repas enregistré à 12:30 est du jour
        let (dayStart, dayEnd) = GoalDay.mealDayRange(day)
        let meals = try await Meal.query(on: db)
            .filter(\.$user.$id == userID)
            .filter(\.$date >= dayStart)
            .filter(\.$date < dayEnd)
            .with(\.$mealType)
            .all()
            .sorted { $0.mealType.mealOrder < $1.mealType.mealOrder }
            
        let items = try await MealItem.query(on: db)
            .filter(\.$id.$meal.$id ~~ meals.compactMap(\.id))
            .all()
            
        let measures = try await FoodMeasure.query(on: db)
            .filter(\.$id ~~ items.compactMap { $0.id?.$foodMeasure.id })
            .with(\.$food)
            .with(\.$foodUnit)
            .all()
            
        return try meals.map { meal in
            
            try meal.toDTO(type: meal.mealType, items: items.filter { $0.id?.$meal.id == meal.id }, measures: measures)
            
        }
        
    }
    
    //Kcal brûlées entre deux instants (la journée dans le fuseau de l'iPhone), en SQL écrit à la main ; une activité sans calories compte 0
    private func burnedKcal(userID: UUID, from start: Date, to end: Date, on db: any Database) async throws -> Int {
        
        guard let sql = db as? any SQLDatabase else { throw Abort(.internalServerError) }
        
        let row = try await sql.raw("""
            SELECT CAST(COALESCE(SUM(burned_calories), 0) AS SIGNED) AS burned
            FROM activities
            WHERE user_id = \(bind: userID) AND performed_at >= \(bind: start) AND performed_at < \(bind: end)
            """).first()
            
        return try row?.decode(column: "burned", as: Int.self) ?? 0
        
    }
    
}

extension MealController {
    
    //MARK: F15(modifier un repas) helpers
    
    //Repas de l'utilisateur du jeton, avec son type ; celui d'un autre, ou un identifiant illisible, est introuvable
    private func ownedMeal(req: Request, userID: UUID) async throws -> Meal {
        
        guard let mealID = req.parameters.get("mealID", as: UUID.self),
              let meal = try await Meal.query(on: req.db)
            .filter(\.$id == mealID)
            .filter(\.$user.$id == userID)
            .with(\.$mealType)
            .first() else {
            
            throw MealError.mealNotFound
            
        }
        
        return meal
        
    }
    
    //Ligne d'un de mes repas ; une mesure absente du repas est introuvable
    private func ownedItem(req: Request, userID: UUID) async throws -> (Meal, MealItem) {
        
        let meal = try await ownedMeal(req: req, userID: userID)
        
        guard let measureID = req.parameters.get("foodMeasureID", as: UUID.self),
              let item = try await MealItem.query(on: req.db)
            .filter(\.$id.$meal.$id == meal.requireID())
            .filter(\.$id.$foodMeasure.$id == measureID)
            .first() else {
            
            throw MealError.foodNotFound
            
        }
        
        return (meal, item)
        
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
