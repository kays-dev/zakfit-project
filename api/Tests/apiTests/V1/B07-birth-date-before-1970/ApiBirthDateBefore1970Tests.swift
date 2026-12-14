// Tests du correctif B07 (birth-date-before-1970) : une date de naissance de 15 à 100 ans s'enregistre et se relit, même avant 1970 et avec une fraction de seconde.

@testable import api
import Fluent
import Testing
import VaporTesting

extension DatabaseTests {
    @Suite("B07 · birth-date-before-1970 : dates de naissance avant 1970", .serialized)
    struct ApiBirthDateBefore1970Tests {
        
        @Test("Une personne de 100 ans ou de 15 ans s'inscrit (date avec fraction de seconde) et son profil se relit au jour près", arguments: [100, 15])
        func testRegisterWithFractionReadsBack(age: Int) async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Anniversaire passé d'un jour, envoyée en JSON avec une fraction de seconde (cas qui cassait avant 1970)
                let birthDate = birthDate(years: age, days: -1)
                
                // Act : agir
                let token = try await register(birthDate: birthDate, on: app)
                
                // Assert : vérifier
                // Le profil se relit, la date rangée au jour (minuit UTC)
                let profile = try await readProfile(token: token, on: app)
                #expect(profile.birthDate == GoalDay.startOfDay(birthDate))
                
            }
        }
        
        @Test("Une date avant 1970 avec fraction de seconde, rangée par le modèle, s'enregistre et se relit (cause du bug)")
        func testFractionalDateBefore1970ReadsBack() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // 99 ans : « aujourd'hui moins 99 ans » garde la fraction de seconde du moment
                let birthDate = birthDate(years: 99, days: -1)
                let user = User(firstName: "Kayla", lastName: "Stanford", email: "kayla@zakfit.app", passwordHash: try Bcrypt.hash("MotDePasse2026"), gender: .female)
                
                // Act : agir
                user.setBirthDate(birthDate)
                try await user.save(on: app.db)
                
                // Assert : vérifier
                // Relue depuis la base sans erreur, au jour près
                let saved = try #require(try await User.find(user.requireID(), on: app.db))
                #expect(saved.birthDate == GoalDay.startOfDay(birthDate))
                
            }
        }
        
        @Test("Une date de naissance avant 1970 (fraction de seconde) modifiée depuis le Profil se relit, et l'objectif calculé suit")
        func testProfileUpdateBefore1970ReadsBack() async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Un compte de 30 ans, puis une date de naissance à 80 ans (avant 1970)
                let token = try await register(birthDate: birthDate(years: 30, days: -1), on: app)
                let newBirthDate = birthDate(years: 80, days: -1)
                
                // Act : agir
                try await app.testing().test(.PATCH, "/main/me", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    req.headers.contentType = .json
                    req.body = ByteBuffer(string: #"{"birthDate": "\#(fractionalText(newBirthDate))"}"#)
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    // 200 et la date rangée au jour
                    #expect(res.status == .ok, "\(res.body.string)")
                    let profile = try res.content.decode(UserResponseDTO.self)
                    #expect(profile.birthDate == GoalDay.startOfDay(newBirthDate))
                    
                })
                
                // Assert : vérifier
                // Relue depuis la base, et le calcul automatique compte 80 ans
                let profile = try await readProfile(token: token, on: app)
                #expect(profile.birthDate == GoalDay.startOfDay(newBirthDate))
                try await app.testing().test(.GET, "/main/goals/estimate", beforeRequest: { req in
                    
                    req.headers.bearerAuthorization = BearerAuthorization(token: token)
                    
                }, afterResponse: { res in
                    
                    #expect(res.status == .ok, "\(res.body.string)")
                    let estimate = try res.content.decode(GoalEstimateResponseDTO.self)
                    #expect(estimate.dailyCalories == CalorieGoalCalculator.dailyCalories(weightKg: 70, heightCm: 168, age: 80, gender: .unspecified, activityLevel: .moderate, healthGoal: .lose))
                    
                })
                
            }
        }
        
        @Test("Le jour d'anniversaire compte : 100 ans et 15 ans aujourd'hui sont acceptés ; 101 ans aujourd'hui et 15 ans demain répondent 400 et nomment le champ", arguments: [
            (years: 100, days: 0, isAccepted: true),
            (years: 15, days: 0, isAccepted: true),
            (years: 101, days: 0, isAccepted: false),
            (years: 15, days: 1, isAccepted: false)
        ])
        func testBirthdayBounds(years: Int, days: Int, isAccepted: Bool) async throws {
            try await withTestApp { app in
                
                // Arrange : préparer
                // Née ce jour-là, à l'heure du moment
                let birthDate = birthDate(years: years, days: days)
                
                // Act : agir
                try await app.testing().test(.POST, "/main/auth/register", beforeRequest: { req in
                    
                    req.headers.contentType = .json
                    req.body = ByteBuffer(string: registerJSON(birthDate: birthDate))
                    
                }, afterResponse: { res in
                    
                    // Assert : vérifier
                    // Âge compté au jour de naissance ; message de l'ADR-0017 sinon
                    if isAccepted {
                        
                        #expect(res.status == .created, "\(res.body.string)")
                        
                    } else {
                        
                        #expect(res.status == .badRequest)
                        let error = try res.content.decode(ErrorResponseDTO.self)
                        #expect(error.reason == "Date de naissance pour un âge entre 15 et 100 ans")
                        
                    }
                    
                })
                
                // Assert : vérifier
                // Compte créé seulement dans les bornes
                #expect(try await User.query(on: app.db).count() == (isAccepted ? 1 : 0))
                
            }
        }
        
    }
}

extension DatabaseTests.ApiBirthDateBefore1970Tests {
    
    //MARK: B07(dates de naissance avant 1970) helpers
    
    //Aujourd'hui moins des années et plus des jours (comptés en UTC), à l'heure du moment, avec une demi-seconde
    private func birthDate(years: Int, days: Int) -> Date {
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let now = Date().addingTimeInterval(0.5 - Date().timeIntervalSince1970.truncatingRemainder(dividingBy: 1))
        
        return calendar.date(byAdding: DateComponents(year: -years, day: days), to: now)!
        
    }
    
    //Date ISO 8601 avec fraction de seconde (« 1926-12-13T14:05:30.500Z »)
    private func fractionalText(_ date: Date) -> String {
        
        date.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: true))
        
    }
    
    //Corps d'inscription écrit à la main : l'encodeur des tests couperait la fraction de seconde
    private func registerJSON(birthDate: Date) -> String {
        
        #"{"firstName": "Kayla", "lastName": "Stanford", "email": "kayla@zakfit.app", "password": "MotDePasse2026", "birthDate": "\#(fractionalText(birthDate))", "heightCm": 168, "weightKg": 70, "activityLevel": "moderate", "dietaryRestriction": "no_restriction", "healthGoal": "lose"}"#
        
    }
    
    //S'inscrire et renvoyer le jeton
    private func register(birthDate: Date, on app: Application) async throws -> String {
        
        var token = ""
        
        try await app.testing().test(.POST, "/main/auth/register", beforeRequest: { req in
            
            req.headers.contentType = .json
            req.body = ByteBuffer(string: registerJSON(birthDate: birthDate))
            
        }, afterResponse: { res in
            
            #expect(res.status == .created, "\(res.body.string)")
            token = try res.content.decode(AuthResponseDTO.self).token
            
        })
        
        return token
        
    }
    
    //Relire le profil (GET /main/me)
    private func readProfile(token: String, on app: Application) async throws -> UserResponseDTO {
        
        var profile: UserResponseDTO?
        
        try await app.testing().test(.GET, "/main/me", beforeRequest: { req in
            
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
            
        }, afterResponse: { res in
            
            #expect(res.status == .ok, "\(res.body.string)")
            profile = try res.content.decode(UserResponseDTO.self)
            
        })
        
        return try #require(profile)
        
    }
    
}
