import SwiftUI

struct LiveCaptureView: View {
    @ObservedObject var store: ScanFeatureStore

    private var viewState: LiveCaptureViewState {
        store.liveViewState
    }

    var body: some View {
        Group {
            if let project = viewState.project {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        introCard(project)
                        liveViewport
                        statusCard
                        saveCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
                .background(AppTheme.canvas.ignoresSafeArea())
                .navigationTitle("Live AR Scan")
                .navigationBarTitleDisplayMode(.inline)
            } else {
                ContentUnavailableView(
                    "Проект не найден",
                    systemImage: "camera.viewfinder",
                    description: Text("Локальный проект исчез до запуска live scan.")
                )
            }
        }
        .onAppear {
            store.send(.live(.viewportAppeared))
        }
        .onDisappear {
            store.send(.live(.viewportDisappeared))
        }
    }

    private func introCard(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(project.title)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(AppTheme.textPrimary)

            Text("Этот экран поднимает реальную AR-сессию, сохраняет snapshot и при достаточном mesh пытается построить 2D contour потолка.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private var liveViewport: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Live session")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            LiveARSessionView(
                controller: store.arSessionController,
                supportsSceneMesh: viewState.capabilities.supportsSceneMesh
            )
                .frame(maxWidth: .infinity)
                .frame(height: 360)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(AppTheme.outline, lineWidth: 1)
                )

            Text("При первом открытии iOS запросит доступ к камере через `NSCameraUsageDescription`.")
                .font(.footnote)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Состояние сессии")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            DetailLine(title: "Трекинг", value: viewState.telemetry.trackingSummary)
            DetailLine(title: "Mesh anchors", value: "\(viewState.telemetry.meshAnchorCount)")
            DetailLine(title: "Plane anchors", value: "\(viewState.telemetry.planeAnchorCount)")
            DetailLine(title: "Карта", value: viewState.telemetry.worldMappingSummary)

            if let errorMessage = viewState.errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.danger)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private var saveCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Сохранить snapshot")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            Text("Кнопка ниже сохраняет кадр из `ARView`, обновляет проект и пытается извлечь contour из текущего mesh.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            Button {
                store.send(.live(.saveTapped))
            } label: {
                HStack {
                    if viewState.isSaving {
                        ProgressView()
                            .tint(.white)
                    }

                    Text(viewState.isSaving ? "Сохраняем snapshot..." : "Сохранить текущий кадр")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .foregroundStyle(Color.white)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(AppTheme.accentStrong)
                )
            }
            .buttonStyle(.plain)
            .disabled(viewState.isSaving)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }
}

private struct DetailLine: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)

            Text(value)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}
