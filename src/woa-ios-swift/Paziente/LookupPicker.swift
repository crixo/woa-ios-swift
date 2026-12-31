import SwiftUI

struct LookupPicker<Option: Hashable>: View {
    let title: LocalizedStringKey
    @Binding var selection: String
    let options: [Option]
    let optionValue: (Option) -> String
    let optionLabel: (Option) -> String
    let required: Bool

    init(
        title: LocalizedStringKey,
        selection: Binding<String>,
        options: [Option],
        optionValue: @escaping (Option) -> String,
        optionLabel: @escaping (Option) -> String,
        required: Bool = false
    ) {
        self.title = title
        _selection = selection
        self.options = options
        self.optionValue = optionValue
        self.optionLabel = optionLabel
        self.required = required
    }

    var body: some View {
        HStack {
            Picker(title, selection: $selection) {
                Text("paziente.lookup.placeholder").tag("")
                ForEach(options, id: \.self) { option in
                    Text(optionLabel(option)).tag(optionValue(option))
                }
            }
            if required { Text("*") }
        }
    }
}
