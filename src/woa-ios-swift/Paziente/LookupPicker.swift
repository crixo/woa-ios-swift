import SwiftUI

struct LookupPicker<Option: Hashable>: View {
    let title: LocalizedStringKey
    @Binding var selection: String
    let options: [Option]
    let optionValue: (Option) -> String
    let optionLabel: (Option) -> String

    var body: some View {
        Picker(title, selection: $selection) {
            Text("paziente.lookup.placeholder").tag("")
            ForEach(options, id: \.self) { option in
                Text(optionLabel(option)).tag(optionValue(option))
            }
        }
    }
}
