import SwiftUI

/// A menu of tags already in use, so a tag only ever has to be typed once. Ticks
/// mark the ones already applied; picking one toggles it.
struct TagPickerMenu: View {
    let choices: [String]
    let selected: [String]
    var systemImage: String = "tag"
    var onToggle: (String) -> Void
    var onClear: (() -> Void)? = nil

    var body: some View {
        Menu {
            if choices.isEmpty {
                Text("No tags yet — type one to start")
            } else {
                ForEach(choices, id: \.self) { tag in
                    Button {
                        onToggle(tag)
                    } label: {
                        if selected.contains(tag) {
                            Label(tag, systemImage: "checkmark")
                        } else {
                            Text(tag)
                        }
                    }
                }
            }

            if let onClear, !selected.isEmpty {
                Divider()
                Button("Clear", action: onClear)
            }
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 11))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .tint(Theme.accent)
    }
}
