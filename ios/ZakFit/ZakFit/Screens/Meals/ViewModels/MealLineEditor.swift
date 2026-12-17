// Modifier une ligne de repas, partagé par Repas et Résumé : ouvrir la fiche (aliment relu), enregistrer (quantité, unité, repas), retirer ;
// chaque envoi est suivi d'un rechargement de l'écran ; un échec s'affiche en alerte, une session expirée ramène à la connexion sans alerte.

import Foundation
import Observation

@MainActor
@Observable
final class MealLineEditor {
    
    // MARK: - État
    // Ligne ouverte dans la fiche de l'aliment, échec d'une action (alerte)
    var editing: EditingLine?
    var actionError: String?
    
    // MARK: - Données
    private let service: any MealServicing
    private let foodService: any FoodServicing
    // Relire l'écran après un envoi (réussi ou non), donné par le ViewModel de l'écran
    var reload: () async -> Void = { }
    // Prévenir les autres onglets qu'une donnée a changé
    var onChange: () -> Void = { }
    
    init(service: any MealServicing, foodService: any FoodServicing) {
        
        self.service = service
        self.foodService = foodService
        
    }
    
    // MARK: - Intentions
    
    //Toucher une ligne : relire l'aliment et ses unités, puis ouvrir sa fiche
    func open(_ item: MealItemResponse, in meal: MealResponse) async {
        
        do {
            
            let food = try await foodService.fetchFood(item.foodId)
            editing = EditingLine(meal: meal, item: item, food: food)
            
        } catch {
            
            show(error)
            
        }
        
    }
    
    //« Enregistrer » dans la fiche : quantité, unité et repas de la ligne ouverte (F35 : un autre repas du même jour)
    func save(_ selection: SelectedFood) async {
        
        guard let line = editing else { return }
        
        editing = nil
        
        await perform { try await self.service.updateItem(mealID: line.meal.id, foodMeasureID: line.item.foodMeasureId, EditMealItemRequest(quantity: selection.quantity, foodMeasureId: selection.measure.id, mealType: selection.mealType)) }
        
    }
    
    //« Retirer » dans la fiche de la ligne ouverte
    func removeEditing() async {
        
        guard let line = editing else { return }
        
        editing = nil
        await remove(line.item, from: line.meal)
        
    }
    
    //Retirer une ligne ; la dernière supprime le repas
    func remove(_ item: MealItemResponse, from meal: MealResponse) async {
        
        await perform { try await self.service.removeItem(mealID: meal.id, foodMeasureID: item.foodMeasureId) }
        
    }
    
    //Envoyer un changement de l'écran (ligne, ou repas supprimé dans Repas), prévenir les autres onglets, puis relire l'écran ;
    //un échec s'affiche en alerte, l'écran est relu quand même (dans l'app, le rechargement des onglets relit aussi cet écran : une lecture de plus, sans effet visible)
    func perform(_ send: () async throws -> Void) async {
        
        do {
            
            try await send()
            onChange()
            
        } catch {
            
            // Session expirée : l'app revient à la connexion, rien à relire
            if case APIError.badStatus(401) = error { return }
            
            show(error)
            
        }
        
        await reload()
        
    }
    
    // Session expirée : l'app revient déjà à la connexion, pas d'alerte en plus
    private func show(_ error: any Error) {
        
        if case APIError.badStatus(401) = error { return }
        
        actionError = (error as? APIError)?.message ?? APIError.invalidResponse.message
        
    }
    
}
