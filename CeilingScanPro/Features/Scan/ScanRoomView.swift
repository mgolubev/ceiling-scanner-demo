import SwiftUI

struct ScanRoomView: View {
    @StateObject private var store: ScanFeatureStore

    @Environment(\.dismiss) private var dismiss

    init(projectID: Project.ID, store: ProjectStore) {
        _store = StateObject(
            wrappedValue: ScanFeatureStore(
                projectID: projectID,
                projectStore: store
            )
        )
    }

    private var viewState: ScanRoomViewState {
        store.roomViewState
    }

    var body: some View {
        Group {
            if let project = viewState.project {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        projectCard(project)
                        capabilityCard
                        pipelineCard
                        actionsCard(project)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
                .background(AppTheme.canvas.ignoresSafeArea())
                .navigationTitle("Scan Room")
                .navigationBarTitleDisplayMode(.inline)
            } else {
                ContentUnavailableView(
                    "Проект не найден",
                    systemImage: "sensor.tag.radiowaves.forward",
                    description: Text("Выбранный проект больше не доступен.")
                )
            }
        }
        .task {
            store.send(.task)
        }
        .onChange(of: viewState.shouldDismiss) { _, shouldDismiss in
            if shouldDismiss {
                store.send(.dismissHandled)
                dismiss()
            }
        }
        .navigationDestination(
            isPresented: Binding(
                get: { viewState.isLiveCapturePresented },
                set: { isPresented in
                    if !isPresented {
                        store.send(.liveCaptureDismissed)
                    }
                }
            )
        ) {
            LiveCaptureView(store: store)
        }
    }

    private func projectCard(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(project.title)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(AppTheme.textPrimary)

            Text(project.siteName)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            Text("Этот экран связан с проектом помещения. Здесь можно запустить AR-сканирование, сохранить подготовленный контур и перейти к дальнейшему планированию.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard(padding: 22)
    }

    private var capabilityCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Возможности устройства")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            CapabilityRow(
                title: "World Tracking",
                isSupported: viewState.capabilities.supportsWorldTracking,
                summary: "Базовая AR-сессия для ориентации в помещении."
            )
            CapabilityRow(
                title: "Mesh Reconstruction",
                isSupported: viewState.capabilities.supportsSceneMesh,
                summary: "Ключевой индикатор LiDAR-готовности для захвата геометрии комнаты."
            )
            CapabilityRow(
                title: "Mesh Classification",
                isSupported: viewState.capabilities.supportsClassifiedMesh,
                summary: "Пока используется как диагностический индикатор для будущего уточнения surface semantics."
            )

            Text(viewState.capabilities.availabilityTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.accentStrong)

            Text(viewState.capabilities.availabilitySummary)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private var pipelineCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Возможности сканирования")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            MilestoneLine(text: "Проверяет, готово ли устройство к LiDAR mesh capture.")
            MilestoneLine(text: "Сохраняет результат в проект помещения и сразу обновляет рабочие данные.")
            MilestoneLine(text: "Поддерживает режим совместимости для устройств без LiDAR.")
            MilestoneLine(text: "Позволяет получить contour из mesh или использовать подготовленный контур для быстрого старта.")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func actionsCard(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Режимы сканирования")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            if viewState.isLiveCaptureAvailable {
                Button {
                    store.send(.liveScanTapped)
                } label: {
                    actionLabel(
                        title: "Открыть AR-сканирование",
                        summary: viewState.capabilities.liveCaptureSummary
                    )
                } 
                .buttonStyle(.plain)
            } else {
                Text("На этом устройстве доступен режим подготовки контура без live AR-сессии.")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.bottom, 4)
            }

            Button {
                store.send(.presetTapped(viewState.recommendedPreset))
            } label: {
                actionLabel(
                    title: viewState.recommendedPreset.title,
                    summary: viewState.recommendedPreset.actionSummary
                )
            }
            .buttonStyle(.plain)

            if viewState.showFallbackDemoRoom {
                Button {
                    store.send(.presetTapped(.demoRoom))
                } label: {
                    actionLabel(
                        title: "Сохранить подготовленный контур",
                        summary: "Позволяет быстро перейти к планированию потолка."
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func actionLabel(title: String, summary: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color.white)

            Text(summary)
                .font(.footnote)
                .foregroundStyle(Color.white.opacity(0.9))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.accentStrong)
        )
    }
}

private struct CapabilityRow: View {
    let title: String
    let isSupported: Bool
    let summary: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: isSupported ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(isSupported ? AppTheme.success : AppTheme.warning)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Text(summary)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }
}

private struct MilestoneLine: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "point.3.connected.trianglepath.dotted")
                .foregroundStyle(AppTheme.accent)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}
