// Tests du correctif B07 (birth-date-before-1970) : bornes du sélecteur de 100 à 15 ans, profil d'avant 1970 relu, ouverture en 2000 à l'inscription et dans le Profil.

import Foundation
import Testing
@testable import ZakFit

@MainActor
@Suite("B07 · birth-date-before-1970 : sélecteur de date de naissance")
struct IosBirthDateBefore1970Tests {
    
    @Test("Le sélecteur va de 100 ans (1926) à 15 ans (2011), bornes comptées depuis aujourd'hui")
    func testRangeGoesFrom100To15Years() {
        
        // Arrange : préparer
        // Aujourd'hui : 14 décembre 2026, 15 h
        let calendar = Calendar(identifier: .gregorian)
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 15))!
        
        // Act : agir
        let range = BirthDate.range(now: now, calendar: calendar)
        
        // Assert : vérifier
        #expect(calendar.dateComponents([.year, .month, .day], from: range.lowerBound) == DateComponents(year: 1926, month: 12, day: 14))
        #expect(calendar.dateComponents([.year, .month, .day], from: range.upperBound) == DateComponents(year: 2011, month: 12, day: 14))
        
    }
    
    @Test("Les deux bornes du sélecteur sont des âges acceptés, même le matin avant midi UTC ; un an de plus, le message s'affiche")
    func testBoundsAreAcceptedAges() {
        
        // Arrange : préparer
        // Aujourd'hui : 14 décembre 2026 à 1 h UTC (2 h à Paris)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let now = utc.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 1))!
        let range = BirthDate.range(now: now)
        let tooOld = Calendar.current.date(byAdding: .year, value: -1, to: range.lowerBound)!
        
        // Act : agir
        let messages = [range.lowerBound, range.upperBound, tooOld].map { BirthDate.message(for: $0, now: now) }
        
        // Assert : vérifier
        #expect(messages == [nil, nil, BirthDate.ageMessage])
        
    }
    
    @Test("Un profil né en 1926 se relit : le Profil affiche le 14 décembre 1926 sur l'iPhone, sans message d'âge")
    func testProfileBefore1970ReadsBack() async throws {
        
        // Arrange : préparer
        // L'API renvoie le jour à minuit UTC
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let service = StubProfileService()
        service.profile.birthDate = utc.date(from: DateComponents(year: 1926, month: 12, day: 14))
        let viewModel = ProfileViewModel(store: ProfileStore(service: service))
        
        // Act : agir
        await viewModel.load()
        
        // Assert : vérifier
        // Le 14/12/2026 à 1 h UTC, la personne a 100 ans
        let birthDate = try #require(viewModel.birthDate)
        #expect(Calendar.current.dateComponents([.year, .month, .day], from: birthDate) == DateComponents(year: 1926, month: 12, day: 14))
        #expect(BirthDate.message(for: birthDate, now: utc.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 1))!) == nil)
        
    }
    
    @Test("À l'inscription, « Choisis ta date de naissance » ouvre le sélecteur en 2000, sur le jour d'aujourd'hui")
    func testSignUpStartsIn2000() {
        
        // Arrange : préparer
        let auth = StubAuthService()
        let viewModel = SignUpViewModel(sessionStore: SessionStore(keychain: auth.tokens, service: auth), goalService: StubGoalService())
        let today = Calendar.current.dateComponents([.month, .day], from: Date())
        
        // Act : agir
        viewModel.startBirthDate()
        
        // Assert : vérifier
        #expect(viewModel.birthDate.map { Calendar.current.dateComponents([.year, .month, .day], from: $0) } == DateComponents(year: 2000, month: today.month, day: today.day))
        #expect(viewModel.birthDateMessage == nil)
        
    }
    
    @Test("Dans le Profil, « Choisis ta date de naissance » ouvre le sélecteur en 2000 et la modification peut s'enregistrer")
    func testProfileStartsIn2000() async {
        
        // Arrange : préparer
        // Un profil sans date de naissance
        let service = StubProfileService()
        service.profile.birthDate = nil
        let viewModel = ProfileViewModel(store: ProfileStore(service: service))
        await viewModel.load()
        
        // Act : agir
        viewModel.startBirthDate()
        
        // Assert : vérifier
        #expect(viewModel.birthDate.map { Calendar.current.component(.year, from: $0) } == BirthDate.defaultYear)
        #expect(viewModel.birthDateMessage == nil)
        #expect(viewModel.canSave)
        
    }
    
}
