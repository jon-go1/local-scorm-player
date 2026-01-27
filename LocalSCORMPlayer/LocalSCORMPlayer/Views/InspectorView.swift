import SwiftUI

/// Inspector panel with API Log and Session State tabs
public struct InspectorView: View {
    @ObservedObject public var apiBridge: SCORMAPIBridge
    @State private var selectedTab: InspectorTab = .apiLog
    @State private var searchText = ""

    public enum InspectorTab: String, CaseIterable {
        case apiLog = "API Log"
        case sessionState = "Session State"
    }

    public init(apiBridge: SCORMAPIBridge) {
        self.apiBridge = apiBridge
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Tab picker
            Picker("", selection: $selectedTab) {
                ForEach(InspectorTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(8)

            Divider()

            // Content based on selected tab
            switch selectedTab {
            case .apiLog:
                APILogView(apiBridge: apiBridge)
            case .sessionState:
                StateTreeView(apiBridge: apiBridge)
            }
        }
        .frame(minWidth: 280)
    }
}

/// View showing the API call log
public struct APILogView: View {
    @ObservedObject public var apiBridge: SCORMAPIBridge
    @State private var searchText = ""
    @State private var showErrorsOnly = false

    public init(apiBridge: SCORMAPIBridge) {
        self.apiBridge = apiBridge
        debugLog("[APILogView] init with apiBridge: \(ObjectIdentifier(apiBridge)), calls: \(apiBridge.apiCalls.count)")
    }

    public var body: some View {
        let _ = debugLog("[APILogView] body computed, calls: \(apiBridge.apiCalls.count), filtered: \(filteredCalls.count)")
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                // Search
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Filter...", text: $searchText)
                        .textFieldStyle(.plain)
                }
                .padding(6)
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(6)

                // Errors only toggle
                Toggle("Errors", isOn: $showErrorsOnly)
                    .toggleStyle(.checkbox)
                    .controlSize(.small)

                Spacer()

                // Clear button
                Button {
                    apiBridge.clearLog()
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .disabled(apiBridge.apiCalls.isEmpty)
            }
            .padding(8)

            Divider()

            // Log entries
            if filteredCalls.isEmpty {
                VStack {
                    Spacer()
                    Text(apiBridge.apiCalls.isEmpty ? "No API calls yet" : "No matching calls")
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(filteredCalls) { call in
                                APICallRow(call: call)
                                    .id(call.id)
                            }
                        }
                        .padding(4)
                    }
                    .onChange(of: apiBridge.apiCalls.count) { _ in
                        // Auto-scroll to bottom
                        if let lastCall = apiBridge.apiCalls.last {
                            withAnimation {
                                proxy.scrollTo(lastCall.id, anchor: .bottom)
                            }
                        }
                    }
                }
            }
        }
    }

    private var filteredCalls: [APICall] {
        var calls = apiBridge.apiCalls

        if showErrorsOnly {
            calls = calls.filter { $0.isError }
        }

        if !searchText.isEmpty {
            let search = searchText.lowercased()
            calls = calls.filter {
                $0.method.lowercased().contains(search) ||
                $0.parameters.joined().lowercased().contains(search) ||
                $0.returnValue.lowercased().contains(search)
            }
        }

        return calls
    }
}

/// Single API call log entry
public struct APICallRow: View {
    public let call: APICall

    public init(call: APICall) {
        self.call = call
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .top, spacing: 6) {
                // Timestamp
                Text(call.formattedTimestamp)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.tertiary)
                    .frame(width: 70, alignment: .leading)

                // Method and parameters
                VStack(alignment: .leading, spacing: 1) {
                    Text(call.displaySignature)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(call.isError ? .red : .primary)
                        .lineLimit(2)

                    // Return value
                    if !call.returnValue.isEmpty || call.isError {
                        HStack(spacing: 4) {
                            Text("\u{2192}")
                                .foregroundStyle(.tertiary)
                            Text(call.returnValue.isEmpty ? "(empty)" : truncateValue(call.returnValue))
                                .foregroundStyle(call.isError ? .red : .secondary)
                        }
                        .font(.system(.caption2, design: .monospaced))
                    }
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(call.isError ? Color.red.opacity(0.1) : Color.clear)
        .cornerRadius(4)
    }

    private func truncateValue(_ value: String) -> String {
        if value.count > 50 {
            return String(value.prefix(47)) + "..."
        }
        return value
    }
}
