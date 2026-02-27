import SwiftUI

/// Tree view showing the current SCORM data model state
public struct StateTreeView: View {
    @ObservedObject public var apiBridge: SCORMAPIBridge
    @State private var searchText = ""
    @State private var expandedGroups: Set<String> = []

    public init(apiBridge: SCORMAPIBridge) {
        self.apiBridge = apiBridge
    }

    /// The language preference key for the current SCORM version
    private var languageKey: String {
        apiBridge.version == .scorm12
            ? "cmi.student_preference.language"
            : "cmi.learner_preference.language"
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("Filter elements...", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color(nsColor: .controlBackgroundColor))

            Divider()

            // Data tree
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(filteredGroups, id: \.name) { group in
                        GroupRow(
                            group: group,
                            isExpanded: expandedGroups.contains(group.name),
                            onToggle: { toggleGroup(group.name) },
                            editableKey: languageKey,
                            onEdit: { key, value in
                                apiBridge.setUserOverride(key, value: value)
                            }
                        )
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var filteredGroups: [DataGroup] {
        let sortedData = apiBridge.sortedData
        let modificationTimes = apiBridge.modificationTimes
        var groups: [String: [DataElement]] = [:]

        for (key, value) in sortedData {
            // Skip empty values if searching
            if !searchText.isEmpty && value.isEmpty { continue }

            // Filter by search text
            if !searchText.isEmpty && !key.lowercased().contains(searchText.lowercased()) {
                continue
            }

            // Group by first two path components (e.g., "cmi.core")
            let components = key.components(separatedBy: ".")
            let groupName: String
            if components.count >= 2 {
                groupName = "\(components[0]).\(components[1])"
            } else {
                groupName = components[0]
            }

            let element = DataElement(key: key, value: value, modifiedAt: modificationTimes[key])
            groups[groupName, default: []].append(element)
        }

        // Sort elements within groups by modification time (most recent first), then alphabetically
        let sortedGroups = groups.map { groupName, elements in
            let sortedElements = elements.sorted { a, b in
                // Elements with modification times come first, sorted by most recent
                switch (a.modifiedAt, b.modifiedAt) {
                case let (aTime?, bTime?):
                    return aTime > bTime  // Most recent first
                case (nil, _?):
                    return false  // Elements without modification time go last
                case (_?, nil):
                    return true   // Elements with modification time come first
                case (nil, nil):
                    return a.key < b.key  // Alphabetical fallback
                }
            }
            return DataGroup(name: groupName, elements: sortedElements)
        }

        // Sort groups by most recent modification time of any element
        return sortedGroups.sorted { a, b in
            let aMaxTime = a.elements.compactMap { $0.modifiedAt }.max()
            let bMaxTime = b.elements.compactMap { $0.modifiedAt }.max()
            switch (aMaxTime, bMaxTime) {
            case let (aTime?, bTime?):
                return aTime > bTime  // Most recent first
            case (nil, _?):
                return false
            case (_?, nil):
                return true
            case (nil, nil):
                return a.name < b.name  // Alphabetical fallback
            }
        }
    }

    private func toggleGroup(_ name: String) {
        if expandedGroups.contains(name) {
            expandedGroups.remove(name)
        } else {
            expandedGroups.insert(name)
        }
    }
}

struct DataElement: Identifiable {
    let id = UUID()
    let key: String
    let value: String
    let modifiedAt: Date?
}

struct DataGroup: Identifiable {
    var id: String { name }
    let name: String
    let elements: [DataElement]
}

struct GroupRow: View {
    let group: DataGroup
    let isExpanded: Bool
    let onToggle: () -> Void
    let editableKey: String
    let onEdit: (String, String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Group header
            Button(action: onToggle) {
                HStack(spacing: 4) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 12)

                    Text(group.name)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)

                    Text("(\(group.elements.count))")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Elements
            if isExpanded {
                ForEach(group.elements) { element in
                    if element.key == editableKey {
                        EditableElementRow(
                            element: element,
                            onSave: { newValue in
                                onEdit(element.key, newValue)
                            }
                        )
                    } else {
                        ElementRow(element: element)
                    }
                }
            }
        }
    }
}

struct ElementRow: View {
    let element: DataElement

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            // Key
            Text(element.key)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer()

            // Value
            Text(element.value.isEmpty ? "(empty)" : element.value)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(element.value.isEmpty ? .tertiary : .primary)
                .lineLimit(2)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 8)
        .padding(.leading, 20)
        .padding(.vertical, 4)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
    }
}

/// An element row that supports inline editing
struct EditableElementRow: View {
    let element: DataElement
    let onSave: (String) -> Void

    @State private var isEditing = false
    @State private var editValue = ""

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            // Key
            Text(element.key)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer()

            if isEditing {
                // Edit mode
                TextField("Language code", text: $editValue)
                    .font(.system(.caption, design: .monospaced))
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 80)
                    .onSubmit { save() }

                Button {
                    save()
                } label: {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
                .buttonStyle(.plain)

                Button {
                    isEditing = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            } else {
                // Display mode
                Text(element.value.isEmpty ? "(empty)" : element.value)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(element.value.isEmpty ? .tertiary : .primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)

                Button {
                    editValue = element.value
                    isEditing = true
                } label: {
                    Image(systemName: "pencil")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.leading, 20)
        .padding(.vertical, 4)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
    }

    private func save() {
        onSave(editValue)
        isEditing = false
    }
}
