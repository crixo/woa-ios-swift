import Foundation
import SwiftUI
import os

struct PatientDateField: View {
    private let label: LocalizedStringKey
    private let required: Bool
    @Binding private var value: String?
    @State private var selectedDate: Date

    init(_ label: LocalizedStringKey, value: Binding<String?>, required: Bool = false) {
        self.label = label
        self.required = required
        _value = value
        _selectedDate = State(initialValue: value.wrappedValue.flatMap { PatientDate.parse($0) } ?? Date())
    }

    var body: some View {
        if !required {
            Toggle("common.date.include", isOn: Binding(
                get: { value != nil },
                set: { included in
                    if included {
                        selectedDate = Date()
                        value = ISO8601DateFormatter().string(from: selectedDate)
                    } else {
                        value = nil
                    }
                }
            ))
        }
        if required || value != nil {
            if let value, PatientDate.parse(value) != nil {
                DatePicker(label, selection: Binding(
                    get: { selectedDate },
                    set: { date in
                        selectedDate = date
                        self.value = ISO8601DateFormatter().string(from: date)
                    }
                ), displayedComponents: .date)
            } else {
                Text("common.date.invalid")
                Button("common.date.replace") {
                    AppLogger.patients.info("Replacing invalid patient date")
                    selectedDate = Date()
                    value = ISO8601DateFormatter().string(from: selectedDate)
                }
            }
        }
    }
}

#Preview {
    Form {
        PatientDateField("consulto.form.data", value: .constant("2026-01-11T09:00:00Z"), required: true)
    }
}
