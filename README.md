# CeilingScanPro

CeilingScanPro is an iOS prototype for room measurement and ceiling layout planning. The app combines AR/LiDAR room capture, extraction of a 2D ceiling contour, offline-first project storage, and a custom editor for placing fixtures on the resulting plan.

This repository is positioned as a portfolio-style sample for iOS roles that expect experience with offline workflows, AR/LiDAR features, custom SwiftUI interfaces, and unidirectional state management.

## Why this repo is relevant

- Demonstrates an offline-first room scanning workflow with local persistence
- Uses `ARKit` / `RealityKit` and LiDAR capability checks for spatial capture
- Extracts a top-down ceiling contour from `ARMeshAnchor` data
- Shows a custom ceiling editor with gesture-based fixture placement
- Uses `Combine`-driven stores and derived `ViewState` models
- Includes a sync queue prototype to model future server synchronization

## What is implemented in the current repo

- Local room projects stored in `Core Data`
- New project creation and project detail flow
- Device capability checks for AR and LiDAR-based mesh capture
- Live AR session with snapshot saving and contour extraction
- 2D ceiling editor for placing and adjusting fixtures inside the contour
- Custom row actions with `swipeActions` for sync and delete flows
- Draft estimate, project status, and sync-state presentation
- Compatibility mode for devices without LiDAR

## Tech stack

- Modern `Swift`, `SwiftUI`, `Combine`, and Swift Concurrency APIs
- `ARKit` and `RealityKit` for live room scanning and spatial analysis
- `CoreData` for local project persistence and offline mode
- Custom theming and navigation appearance instead of relying only on default system styling
- Gesture-driven interactions for fixture placement in the editor
- Xcode project: `CeilingScanPro.xcodeproj`
- Scheme: `CeilingScanPro`

## Requirements

- Xcode with support for the current project settings
- iOS deployment target configured in the project: `iOS 26.2`
- A physical iPhone or iPad is recommended for AR scanning
- A device with LiDAR is recommended for the full mesh capture flow

The app can be opened in the simulator, but AR scanning and LiDAR-dependent scenarios are intended for a real device.

## Run locally

1. Open `CeilingScanPro.xcodeproj` in Xcode.
2. Select the `CeilingScanPro` scheme.
3. Choose a simulator or physical iOS device.
4. Press `Run`.

You can also inspect the project from Terminal:

```bash
xcodebuild -list -project CeilingScanPro.xcodeproj
```

## Project structure

```text
CeilingScanPro/
|-- App/                App container and root navigation
|-- Core/               Domain models, formatting, design system
|-- Features/
|   |-- Projects/       Project list, details, sync state
|   |-- Scan/           AR capture and scan flow
|   `-- Editor/         2D ceiling editor
|-- Infrastructure/
|   |-- Persistence/    Core Data repositories and mappings
|   `-- Scan/           Frame analysis and snapshot storage
`-- Persistence.swift   Core Data stack
```

## Roadmap ideas

- Replace the simulated sync queue with real server sync over `REST` / `GraphQL` or `gRPC`, and add live `WebSocket` status updates
- Add conflict-aware offline synchronization with retry, backoff, and background refresh policies
- Upgrade the editor from drag gestures to full Apple `DragAndDrop` interactions between palette, canvas, and inspector
- Prototype a `Metal`-backed path for heavier mesh processing and 3D visualization experiments
- Extend the capture pipeline with `Object Capture` exports and richer 3D room artifacts
- Add asset-pipeline documentation for `SF Symbols`, vector PDF assets, and optimized `@3x` raster resources
- Validate universal behavior across LiDAR and non-LiDAR iPhone models and document UI behavior under different iOS settings
- Add tests, screenshots, and CI/CD build verification for the public portfolio version
