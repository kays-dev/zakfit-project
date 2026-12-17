// Repas : journée choisie (aujourd'hui par défaut), filtres appliqués par l'API, résumé du jour (consommé, restant, brûlé, macros) ;
// modifier ou retirer une ligne (MealLineEditor), supprimer un repas (après confirmation), puis relire la journée.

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
        
        // Icône du repas (F35) ; « Tous » et « > 500 kcal » n'en ont pas
        var icon: AppImage.Icon? {
            
            if case .mealType(let type) = self { return type.icon }
            
            return nil
            
        }
        
    }
    
    static let minKcal = 500
    
    // MARK: - État
    private(set) var loadState: LoadState = .loading
    private(set) var day: Date
    private(set) var filter: Filter = .all
    // Aucun jour choisi : l'écran suit aujourd'hui, même après minuit
    private(set) var followsToday = true
    // Repas à supprimer (alerte)
    var mealToDelete: MealResponse?
    
    // MARK: - Données
    private(set) var response: DayMealsResponse?
    
    private let service: any MealServicing
    // Fiche d'une ligne (ouvrir, enregistrer, retirer), partagée avec le Résumé
    let editor: MealLineEditor
    private let calendar: Calendar
    private let now: () -> Date
    
    init(service: any MealServicing, foodService: any FoodServicing, calendar: Calendar = .current, now: @escaping () -> Date = Date.init) {
        
        self.service = service
        editor = MealLineEditor(service: service, foodService: foodService)
        self.calendar = calendar
        self.now = now
        day = calendar.startOfDay(for: now())
        editor.reload = { [weak self] in await self?.load() }
        
    }
    
    // MARK: - Sortie pour affichage
    
    var meals: [MealResponse] {
        
        response?.meals ?? []
        
    }
    
    var isToday: Bool {
        
        calendar.isDate(day, inSameDayAs: now())
        
    }
    
    // Sous-titre sous « Repas » : « Jeudi 11 décembre », « Lundi 1er décembre » (dans le fuseau du calendrier) ; rien pour aujourd'hui
    var dayTitle: String? {
        
        isToday ? nil : DayTitle.text(for: day, calendar: calendar)
        
    }
    
    var consumedText: String {
        
        "\(Int((response?.total.kcal ?? 0).rounded()))"
        
    }
    
    var burnedText: String {
        
        "\(response?.burnedKcal ?? 0)"
        
    }
    
    // Chiffre de l'anneau : le restant (objectif − consommé + brûlé), jamais négatif (dépassé : « kcal en trop ») ; « — » sans objectif ce jour-là
    var remainingText: String {
        
        response?.remainingKcal.map { "\(abs(Int($0.rounded())))" } ?? "—"
        
    }
    
    var ringCaption: String {
        
        guard let goal = response?.goal else { return "pas d'objectif\nce jour-là" }
        
        let isOver = (response?.remainingKcal ?? 0).rounded() < 0
        
        return "\(isOver ? "kcal en trop" : "kcal restantes")\nsur \(goal.dailyCalories)"
        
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
    
    // On n'ajoute qu'au jour même (l'ajout se fait toujours aujourd'hui) ; on modifie tous les jours
    var canAdd: Bool {
        
        isToday
        
    }
    
    // Bouton calendrier en orange quand un autre jour qu'aujourd'hui est choisi (comme l'Historique, F35)
    var isCalendarActive: Bool {
        
        !isToday
        
    }
    
    // Objectif du jour pour l'anneau de la fiche de l'aliment
    var dailyCalories: Int? {
        
        response?.goal?.dailyCalories
        
    }
    
    // Alerte de suppression : « Les 2 aliments du déjeuner seront supprimés. »
    func deleteMessage(for meal: MealResponse) -> String {
        
        let count = meal.items.count
        
        return "\(count > 1 ? "Les \(count) aliments" : "L'aliment") \(meal.mealType.complement) \(count > 1 ? "seront supprimés" : "sera supprimé")."
        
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
    
    //Poubelle de la carte : l'alerte demande confirmation
    func askDelete(_ meal: MealResponse) {
        
        mealToDelete = meal
        
    }
    
    //« Supprimer » dans l'alerte : le repas est transmis par l'alerte (SwiftUI la ferme, et vide mealToDelete, avant l'action)
    func confirmDelete(_ meal: MealResponse) async {
        
        mealToDelete = nil
        
        await editor.perform { try await self.service.deleteMeal(meal.id) }
        
    }
    
}
