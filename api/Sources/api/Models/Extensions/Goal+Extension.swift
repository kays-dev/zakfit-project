// Logique propre aux objectifs : copie d'un objectif à partir d'un autre jour (recalcul automatique, F11).

import Fluent
import Foundation

extension Goal {
    
    //Même objectif, à partir d'un autre jour
    func copy(from day: Date) -> Goal {
        
        let goal = Goal()
        goal.$user.id = $user.id
        goal.startDate = day
        goal.calorieMode = calorieMode
        goal.dailyCalories = dailyCalories
        goal.proteinG = proteinG
        goal.carbsG = carbsG
        goal.fatG = fatG
        goal.weeklySessions = weeklySessions
        goal.weeklyBurnedCalories = weeklyBurnedCalories
        goal.weeklyActiveMinutes = weeklyActiveMinutes
        goal.targetWeightKg = targetWeightKg
        goal.targetDate = targetDate
        
        return goal
        
    }
    
}
