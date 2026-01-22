# Local SCORM Player

A native macOS app for loading and playing SCORM 1.2 and SCORM 2004 e-learning packages with an API inspector/logger.

## Features

- **SCORM 1.2 & 2004 Support**: Automatically detects and handles both SCORM versions
- **Drag & Drop**: Simply drag a SCORM .zip package to load
- **API Inspector**: Real-time logging of all SCORM API calls
- **Session State Viewer**: Tree view of current CMI data model values
- **Native macOS App**: Single .app bundle with no external dependencies

## Requirements

- macOS 13.0 (Ventura) or later
- Xcode 15.0+ (for building)
- Swift 5.9+

## Building

```bash
cd LocalSCORMPlayer
swift build
```

For release build:

```bash
swift build -c release
```

## Running Tests

```bash
cd LocalSCORMPlayer
swift test
```

## Usage

1. Launch the app
2. Drag a SCORM .zip package onto the welcome screen, or use File > Open Package
3. The SCORM content will load in the main view
4. Use the inspector panel (right side) to view:
   - **API Log**: All SCORM API calls with timestamps, parameters, and return values
   - **Session State**: Current values of all CMI data model elements

## Architecture

```
LocalSCORMPlayer/
├── App/                      # App entry point and main views
│   ├── LocalSCORMPlayerApp.swift
│   └── ContentView.swift
├── Models/                   # Data models
│   ├── SCORMPackage.swift
│   ├── SCORMDataModel.swift
│   ├── SCORMVersion.swift
│   └── APICall.swift
├── Services/                 # Business logic
│   ├── PackageLoader.swift
│   └── ManifestParser.swift
├── WebView/                  # WKWebView integration
│   ├── SCORMWebView.swift
│   ├── SCORMURLSchemeHandler.swift
│   └── SCORMAPIBridge.swift
├── Views/                    # SwiftUI views
│   ├── PlayerView.swift
│   ├── InspectorView.swift
│   ├── WelcomeView.swift
│   └── StateTreeView.swift
└── Resources/                # JavaScript API scripts
    ├── scorm-api-12.js
    └── scorm-api-2004.js
```

## How It Works

1. **Package Loading**: ZIP files are extracted using ZIPFoundation, and the `imsmanifest.xml` is parsed to determine the SCORM version and launch file.

2. **JavaScript Bridge**: SCORM content expects synchronous API calls (e.g., `API.LMSGetValue()`). The app injects JavaScript that translates these to synchronous XHR requests to a custom `scorm://` URL scheme, which is handled by `WKURLSchemeHandler`.

3. **Data Model**: The app maintains an in-memory SCORM data model that stores all CMI elements and handles get/set operations with proper validation.

## Supported SCORM API Methods

### SCORM 1.2
- `LMSInitialize`, `LMSFinish`
- `LMSGetValue`, `LMSSetValue`
- `LMSCommit`
- `LMSGetLastError`, `LMSGetErrorString`, `LMSGetDiagnostic`

### SCORM 2004
- `Initialize`, `Terminate`
- `GetValue`, `SetValue`
- `Commit`
- `GetLastError`, `GetErrorString`, `GetDiagnostic`

## License

MIT
