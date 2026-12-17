// Historique d'une période (F20) : totaux de chaque jour et objectif de ce jour-là ; toujours pour l'utilisateur du jeton.

import Fluent
import SQLKit
import Vapor

struct HistoryController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PROTÉGÉES DE L'HISTORIQUE (/main/me/history)
        let me = routes.grouped("me")
        
        //GET /main/me/history?from=&to=&tz=
        me.get("history", use: history)
        
    }
    
}

extension HistoryController {
    
    //MARK: F20(consulter l'historique) methods
    
    //Totaux de chaque jour de la période, jours vides à zéro : repas totalisés en SQL écrit à la main, séances rangées au jour de l'iPhone
    @Sendable
    func history(req: Request) async throws -> HistoryResponseDTO {
        
        let userID = try req.auth.require(UserPayload.self).id
        
        guard let query = try? req.query.decode(HistoryQueryDTO.self) else {
            
            throw HistoryError.invalidQuery("Dates au format AAAA-MM-JJ")
            
        }
        
        let (days, utcStart, utcEnd, localStart, localEnd, phoneCalendar) = try query.validate()
        
        guard let sql = req.db as? any SQLDatabase else { throw Abort(.internalServerError) }
        
        let meals = try await mealTotals(userID: userID, start: utcStart, end: utcEnd, on: sql)
        let activities = try await activityTotals(userID: userID, start: localStart, end: localEnd, calendar: phoneCalendar, on: req.db)
        
        // Objectifs commencés avant la fin de la période, du plus ancien au plus récent
        let goals = try await Goal.query(on: req.db)
            .filter(\.$user.$id == userID)
            .filter(\.$startDate < utcEnd)
            .sort(\.$startDate, .ascending)
            .all()
            .map { (start: GoalDay.text(from: $0.startDate, in: GoalDay.utcCalendar), goal: $0.toSummaryDTO()) }
            
        return HistoryResponseDTO(days: days.map { day in
            
            let meal = meals[day]
            let activity = activities[day]
            
            return HistoryDayDTO(
                date: day,
                consumed: meal?.consumed ?? .zero,
                meals: meal?.count ?? 0,
                burnedKcal: activity?.burnedKcal ?? 0,
                minutes: activity?.minutes ?? 0,
                sessions: activity?.sessions ?? 0,
                types: activity?.types ?? [],
                // Objectif du jour : le dernier dont la date de début est antérieure ou égale (dates AAAA-MM-JJ comparées en texte)
                goal: goals.last { $0.start <= day }?.goal
            )
            
        })
        
    }
    
}

extension HistoryController {
    
    //MARK: F20(consulter l'historique) helpers
    
    //Apports et nombre de repas par jour : valeur pour 100 g × quantité × grammes par unité / 100 ; un repas sans aliment ne compte pas
    private func mealTotals(userID: UUID, start: Date, end: Date, on sql: any SQLDatabase) async throws -> [String: (consumed: NutrientsDTO, count: Int)] {
        
        let rows = try await sql.raw("""
            SELECT
                CAST(DATE(m.date) AS DATETIME) AS day,
                CAST(COUNT(DISTINCT m.id) AS SIGNED) AS meals,
                CAST(SUM(f.kcal_100g * mi.quantity * fm.grams_per_unit / 100) AS DOUBLE) AS kcal,
                CAST(SUM(f.protein_100g * mi.quantity * fm.grams_per_unit / 100) AS DOUBLE) AS protein,
                CAST(SUM(f.carbs_100g * mi.quantity * fm.grams_per_unit / 100) AS DOUBLE) AS carbs,
                CAST(SUM(f.fat_100g * mi.quantity * fm.grams_per_unit / 100) AS DOUBLE) AS fat
            FROM meals m
            JOIN meal_items mi ON mi.meal_id = m.id
            JOIN food_measures fm ON fm.id = mi.food_measure_id
            JOIN foods f ON f.id = fm.food_id
            WHERE m.user_id = \(bind: userID) AND m.date >= \(bind: start) AND m.date < \(bind: end)
            GROUP BY DATE(m.date)
            """).all()
            
        var totals: [String: (consumed: NutrientsDTO, count: Int)] = [:]
        
        for row in rows {
            
            // Les repas sont au jour de l'iPhone (minuit UTC, ou une heure de ce jour : regroupés par jour, B08)
            let day = GoalDay.text(from: try row.decode(column: "day", as: Date.self), in: GoalDay.utcCalendar)
            let consumed = NutrientsDTO(
                kcal: try row.decode(column: "kcal", as: Double.self),
                protein: try row.decode(column: "protein", as: Double.self),
                carbs: try row.decode(column: "carbs", as: Double.self),
                fat: try row.decode(column: "fat", as: Double.self)
            ).rounded
            
            totals[day] = (consumed, try row.decode(column: "meals", as: Int.self))
            
        }
        
        return totals
        
    }
    
    //Séances par jour de l'iPhone : kcal brûlées, minutes, nombre et détail par type (une séance sans calories compte 0 kcal)
    private func activityTotals(userID: UUID, start: Date, end: Date, calendar: Calendar, on db: any Database) async throws -> [String: (burnedKcal: Int, minutes: Int, sessions: Int, types: [HistoryTypeDTO])] {
        
        let activities = try await Activity.query(on: db)
            .filter(\.$user.$id == userID)
            .filter(\.$performedAt >= start)
            .filter(\.$performedAt < end)
            .with(\.$activityType)
            .all()
            
        // Les séances sont à leur heure, ramenée au jour dans le fuseau de l'iPhone
        let byDay = Dictionary(grouping: activities) { GoalDay.text(from: $0.performedAt, in: calendar) }
        
        return try byDay.mapValues { sessions in
            
            let byType = Dictionary(grouping: sessions) { $0.$activityType.id }
            
            let types = try byType.map { _, typed in
                
                HistoryTypeDTO(id: try typed[0].activityType.requireID(), name: typed[0].activityType.name, minutes: typed.reduce(0) { $0 + $1.durationMin }, sessions: typed.count)
                
            }
            // Du plus long au plus court, puis par nom
            .sorted { ($0.minutes, $1.name) > ($1.minutes, $0.name) }
            
            return (
                sessions.reduce(0) { $0 + ($1.burnedCalories ?? 0) },
                sessions.reduce(0) { $0 + $1.durationMin },
                sessions.count,
                types
            )
            
        }
        
    }
    
}
