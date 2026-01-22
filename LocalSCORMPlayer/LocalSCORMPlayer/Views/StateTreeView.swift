import SwiftUI

/// Tree view showing the current SCORM data model state
public struct StateTreeView: View {
    @ObservedObject public var apiBridge: SCORMAPIBridge
    @State private var searchText = ""
    @State private var expandedGroups: Set<String> = []

    public init(apiBridge: SCORMAPIBridge) {
        self.apiBridge = apiBridge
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
                            onToggle: { toggleGroup(group.name) }
                        )
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var filteredGroups: [DataGroup] {
        let sortedData = apiBridge.sortedData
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

            let element = DataElement(key: key, value: value)
            groups[groupName, default: []].append(element)
        }

        return groups.map { DataGroup(name: $0.key, elements: $0.value.sorted { $0.key < $1.key }) }
            .sorted { $0.name < $1.name }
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
                    ElementRow(element: element)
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
