import Foundation

struct ConsultoGraph: Identifiable, Hashable {
    var consulto: Consulto
    var esami: [Esame]
    var trattamenti: [Trattamento]
    var valutazioni: [Valutazione]
    var anamnesiProssima: AnamnesiProssima?

    var id: Int { consulto.id }
}
