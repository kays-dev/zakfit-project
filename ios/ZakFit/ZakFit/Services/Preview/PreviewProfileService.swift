// Double du service du profil pour les aperçus Xcode : le profil et la synthèse de Kayla des maquettes.

import Foundation

struct PreviewProfileService: ProfileServicing {
    
    static let kayla = UserResponse(
        id: UUID(),
        firstName: "Kayla",
        lastName: "Stanford",
        email: "kayla.stanford@zakfit.app",
        birthDate: ISO8601DateFormatter().date(from: "1995-04-12T12:00:00Z"),
        gender: .female,
        heightCm: 168,
        weightKg: 72,
        activityLevel: .moderate,
        healthGoal: .lose,
        dietaryRestriction: .noRestriction,
        nutritionPlan: .highProtein
    )
    
    func fetchProfile() async throws -> UserResponse {
        
        Self.kayla
        
    }
    
    func updateProfile(_ request: UpdateProfileRequest) async throws -> UserResponse {
        
        var profile = Self.kayla
        profile.gender = request.gender
        profile.birthDate = request.birthDate
        profile.activityLevel = request.activityLevel
        profile.healthGoal = request.healthGoal
        profile.dietaryRestriction = request.dietaryRestriction
        profile.nutritionPlan = request.nutritionPlan
        
        return profile
        
    }
    
    func changePassword(_ request: ChangePasswordRequest) async throws { }
    
    // Synthèse des maquettes : 1270 kcal restantes, 410 brûlées, 45 min aujourd'hui, 135 / 180 min et 3 séances sur 4 cette semaine
    static let summary = SummaryResponse(
        date: Calendar.current.startOfDay(for: Date()),
        consumed: Nutrients(kcal: 1060, protein: 56, carbs: 139, fat: 18),
        burnedKcal: 410,
        minutes: 45,
        goal: SummaryResponse.Goal(dailyCalories: 1920, proteinG: 130, carbsG: 200, fatG: 60, weeklySessions: 4, weeklyActiveMinutes: 180, weeklyBurnedCalories: nil),
        remainingKcal: 1270,
        week: SummaryResponse.Week(sessions: 3, minutes: 135, burnedKcal: 1230),
        lastActivity: ActivityResponse(id: UUID(), activityType: PreviewActivityService.types[0], performedAt: Calendar.current.date(bySettingHour: 18, minute: 30, second: 0, of: Date()) ?? Date(), durationMin: 45, burnedCalories: 410)
    )
    
    func fetchSummary(day: Date) async throws -> SummaryResponse {
        
        Self.summary
        
    }

    // Historique des maquettes, jour par jour selon le jour de la semaine (lundi : yoga 30 min, mardi : musculation 60 min, jeudi : course 45 min) ; rien après aujourd'hui
    func fetchHistory(from: Date, to: Date) async throws -> HistoryResponse {
        
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        let today = calendar.startOfDay(for: Date())
        let goal = SummaryResponse.Goal(dailyCalories: 1920, proteinG: 130, carbsG: 200, fatG: 60, weeklySessions: 4, weeklyActiveMinutes: 180, weeklyBurnedCalories: 1500)
        let kcal: [Double] = [1880, 1950, 1700, 1060, 1820, 2010, 1640]
        let sessions: [(name: String, minutes: Int, kcal: Int)?] = [("yoga", 30, 120), ("strength_training", 60, 190), nil, ("running", 45, 420), nil, ("running", 40, 380), nil]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        
        var days: [HistoryResponse.Day] = []
        var day = calendar.startOfDay(for: from)
        
        while day <= calendar.startOfDay(for: to) {
            
            let index = (calendar.component(.weekday, from: day) + 5) % 7
            let isPast = day <= today
            let session = isPast ? sessions[index] : nil
            
            days.append(HistoryResponse.Day(
                date: formatter.string(from: day),
                consumed: isPast ? Nutrients(kcal: kcal[index], protein: 78, carbs: 182, fat: 49) : .zero,
                meals: isPast ? 3 : 0,
                burnedKcal: session?.kcal ?? 0,
                minutes: session?.minutes ?? 0,
                sessions: session == nil ? 0 : 1,
                types: session.map { [HistoryResponse.TypeTotal(id: UUID(), name: $0.name, minutes: $0.minutes, sessions: 1)] } ?? [],
                goal: goal
            ))
            
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            
            day = next
            
        }
        
        return HistoryResponse(days: days)
        
    }
    
}
