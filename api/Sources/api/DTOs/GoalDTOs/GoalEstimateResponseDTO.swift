// Objectif calorique estimé : étape 5 de l'onboarding (F04), mode automatique d'Objectifs (F11).

import Vapor

struct GoalEstimateResponseDTO: Content {
    
    var dailyCalories: Int
    // Borne vers laquelle le calcul a été ramené (800 ou 6000 kcal) ; absent sinon
    var bound: CalorieBound? = nil
    
}
