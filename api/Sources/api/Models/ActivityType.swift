// Type d'activité (table activity_types, liste fixe) ; MET pour l'estimation V2.

import Fluent
import Foundation

final class ActivityType: Model, @unchecked Sendable {

    static let schema = "activity_types"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "name")
    var name: String

    @OptionalField(key: "met")
    var met: Double?

    init() { }

}
