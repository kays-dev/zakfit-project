// Aliments : recherche dans Ciqual et dans les aliments personnalisés de l'utilisateur du jeton (F12) ; jamais ceux des autres.

import Fluent
import Vapor

struct FoodController: RouteCollection {
    
    func boot(routes: any RoutesBuilder) throws {
        
        // ROUTES PROTÉGÉES DES ALIMENTS (/main/foods)
        let foods = routes.grouped("foods")
        
        //GET /main/foods?q=pomme&page=1&per=20 ; /main/foods?mine=true pour « Mes aliments »
        foods.get(use: index)
        
    }
    
}

extension FoodController {
    
    //MARK: F12(rechercher un aliment) methods
    
    //Chercher par nom (2 caractères au moins, sans tenir compte des accents ni de la casse) : mes aliments d'abord, puis Ciqual, paginé
    @Sendable
    func index(req: Request) async throws -> Page<FoodResponseDTO> {
        
        let userID = try req.auth.require(UserPayload.self).id
        let mine = req.query[Bool.self, at: "mine"] ?? false
        let search = req.query[String.self, at: "q"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        // « Mes aliments » peut lister sans recherche ; sinon 2 caractères au moins
        if !mine || !search.isEmpty {
            
            guard search.count >= 2 else { throw FoodError.searchTooShort }
            
        }
        
        let query = Food.query(on: req.db)
            .with(\.$foodType)
            .with(\.$measures) { $0.with(\.$foodUnit) }
        
        if mine {
            
            query.filter(\.$user.$id == userID)
            
        } else {
            
            // Ciqual (sans créateur) ou mes aliments ; jamais ceux d'un autre utilisateur
            query.group(.or) { group in
                
                group.filter(\.$user.$id == nil)
                group.filter(\.$user.$id == userID)
                
            }
            
        }
        
        // La collation de la base ignore les accents et la casse
        if !search.isEmpty {
            
            // « % » et « _ » tapés par l'utilisateur sont cherchés tels quels
            let escaped = search.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "%", with: "\\%").replacingOccurrences(of: "_", with: "\\_")
            query.filter(\.$name, .custom("LIKE"), "%\(escaped)%")
            
        }
        
        // Mes aliments en tête (créateur renseigné), puis par nom
        let page = try await query
            .sort(\.$user.$id, .descending)
            .sort(\.$name)
            .paginate(for: req)
        
        return try page.map { try $0.toDTO(for: userID) }
        
    }
    
}
