// Repas : journée choisie (aujourd'hui par défaut), filtres appliqués par l'API, résumé du jour (consommé, restant, brûlé, macros).

import Foundation
import Observation

@MainActor
@Observable
final class MealsViewModel {
    
    // États de l'écran : chargement, erreur (avec « Réessayer »), contenu
    enum LoadState: Equatable {
        
        case loading
        case failed(String)
        case loaded
        
    }
    
    // Puces de filtre (maquettes) : tous, un type de repas, plus de 500 kcal
    enum Filter: Hashable, Identifiable {
        
        case all
        case mealType(MealType)
        case over500
        
        static let allCases: [Filter] = [.all] + MealType.allCases.map { .mealType($0) } + [.over500]
        
        var id: Self { self }
        
        var title: String {
            
            switch self {
            
            case .all : "Tous"
            case .mealType(let type) : type.title
            case .over500 : "> 500 kcal"
                
            }
            
        }
        
    }
    
    static let minKcal = 500
    
    // MARK: - État
    private(set) var loadState: LoadState = .loading
    private(set) var day: Date
    private(set) var filter: Filter = .all
    // Aucun jour choisi : l'écran suit aujourd'hui, même après minuit
    private(set) var followsToday = true
    
    // MARK: - Données
    private(set) var response: DayMealsResponse?
    
    private let service: any MealServicing
    private let calendar: Calendar
    private let now: () -> Date
    
    init(service: any MealServicing, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        
        self.service = service
        self.calendar = calendar
        self.now = now
        day = calendar.startOfDay(for: now())
        
    }
    
    // MARK: - Sortie pour affichage
    
    var meals: [MealResponse] {
        
        response?.meals ?? []
        
    }
    
    var isToday: Bool {
        
        calendar.isDate(day, inSameDayAs: now())
        
    }
    
    // Dernier jour du calendrier : aujourd'hui (pas de jour futur)
    var lastDay: Date {
        
        now()
        
    }
    
    // Sous-titre sous « Repas » : « Jeudi 11 décembre » (dans le fuseau du calendrier) ; rien pour aujourd'hui
    var dayTitle: String? {
        
        guard !isToday else { return nil }
        
        let style = Date.FormatStyle(date: .omitted, time: .omitted, locale: Locale(identifier: "fr_FR"), calendar: calendar, timeZone: calendar.timeZone)
        
        return day.formatted(style.weekday(.wide).day().month(.wide)).capitalizedSentence
        
    }
    
    var consumedText: String {
        
        "\(Int((response?.total.kcal ?? 0).rounded()))"
        
    }
    
    var burnedText: String {
        
        "\(response?.burnedKcal ?? 0)"
        
    }
    
    // Chiffre de l'anneau : le restant (objectif − consommé + brûlé) ; « — » sans objectif ce jour-là
    var remainingText: String {
        
        response?.remainingKcal.map { "\(Int($0.rounded()))" } ?? "—"
        
    }
    
    var ringCaption: String {
        
        guard let goal = response?.goal else { return "pas d'objectif\nce jour-là" }
        
        return "kcal restantes\nsur \(goal.dailyCalories)"
        
    }
    
    // Arc de l'anneau : part de l'objectif du jour déjà consommée (vide en début de journée, maquettes)
    var ringProgress: Double {
        
        guard let response, let goal = response.goal, goal.dailyCalories > 0 else { return 0 }
        
        return min(response.total.kcal / Double(goal.dailyCalories), 1)
        
    }
    
    var macros: [DayMacro] {
        
        let total = response?.total ?? .zero
        let goal = response?.goal
        
        return [
            DayMacro(title: "Protéines", grams: total.protein, goal: goal?.proteinG),
            DayMacro(title: "Glucides", grams: total.carbs, goal: goal?.carbsG),
            DayMacro(title: "Lipides", grams: total.fat, goal: goal?.fatG)
        ]
        
    }
    
    // Journée vide : « Aucun repas aujourd'hui » ; un filtre sans résultat le dit
    var emptyTitle: String {
        
        if filter != .all, response?.total.kcal ?? 0 > 0 { return "Aucun repas pour ce filtre" }
        
        return isToday ? "Aucun repas aujourd'hui" : "Aucun repas ce jour-là"
        
    }
    
    var emptyMessage: String {
        
        if filter != .all, response?.total.kcal ?? 0 > 0 { return "Choisis « Tous » pour revoir toute la journée." }
        
        return isToday ? "Commence par ton \(MealType.suggested(at: now(), calendar: calendar).name.lowercased())." : "Rien n'a été noté ce jour-là."
        
    }
    
    // On n'ajoute qu'au jour même (l'ajout se fait toujours aujourd'hui)
    var canAdd: Bool {
        
        isToday
        
    }
    
    // MARK: - Intentions
    
    //Charger la journée avec le filtre choisi ; garde le contenu affiché pendant un rechargement
    func load() async {
        
        // Après minuit, l'écran passe au nouveau jour s'il suit aujourd'hui
        if followsToday { day = calendar.startOfDay(for: now()) }
        
        if response == nil { loadState = .loading }
        
        let (requestedDay, requestedFilter) = (day, filter)
        let mealType: MealType? = if case .mealType(let type) = requestedFilter { type } else { nil }
        
        do {
            
            let response = try await service.fetchDay(requestedDay, mealType: mealType, minKcal: requestedFilter == .over500 ? Self.minKcal : nil)
            
            // Réponse d'un ancien jour ou d'un ancien filtre (sélections rapides) : ignorée
            guard requestedDay == day, requestedFilter == filter, !Task.isCancelled else { return }
            
            self.response = response
            loadState = .loaded
            
        } catch {
            
            // Chargement annulé (onglet quitté, nouvelle sélection) : pas d'écran d'erreur
            guard requestedDay == day, requestedFilter == filter, !Task.isCancelled else { return }
            
            loadState = .failed((error as? APIError)?.message ?? APIError.invalidResponse.message)
            
        }
        
    }
    
    //Choisir une puce : la liste est rechargée, filtrée par l'API
    func select(_ filter: Filter) async {
        
        guard filter != self.filter else { return }
        
        self.filter = filter
        await load()
        
    }
    
    //Choisir un jour dans le calendrier (jamais après aujourd'hui)
    func select(day date: Date) async {
        
        let newDay = calendar.startOfDay(for: min(date, now()))
        
        followsToday = calendar.isDate(newDay, inSameDayAs: now())
        
        guard newDay != day else { return }
        
        day = newDay
        response = nil
        await load()
        
    }
    
    //Revenir à aujourd'hui
    func goToToday() async {
        
        await select(day: now())
        
    }
    
}

private extension String {
    
    // « jeudi 11 décembre » → « Jeudi 11 décembre »
    var capitalizedSentence: String {
        
        prefix(1).uppercased() + dropFirst()
        
    }
    
}
