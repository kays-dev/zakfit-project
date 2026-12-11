// Suite parente des tests qui passent par le faux réseau (StubURLProtocol) : ils s'exécutent l'un après l'autre.

import Testing

@MainActor
@Suite("Faux réseau partagé", .serialized)
struct NetworkTests {}
