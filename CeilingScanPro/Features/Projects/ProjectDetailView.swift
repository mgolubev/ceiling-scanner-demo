import SwiftUI
import UIKit

struct ProjectDetailView: View {
    let projectID: Project.ID
    @ObservedObject var store: ProjectStore

    private var viewState: ProjectDetailViewState? {
        store.projectDetailViewState(id: projectID)
    }

    var body: some View {
        Group {
            if let viewState {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        overviewCard(viewState)
                        scanActionCard(viewState)
                        editorActionCard(viewState)
                        snapshotSection(viewState)
                        captureSection(viewState)
                        estimateSection(viewState)
                        roadmapSection(viewState)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
                .background(AppTheme.canvas.ignoresSafeArea())
                .navigationTitle(viewState.navigationTitle)
                .navigationBarTitleDisplayMode(.inline)
            } else {
                ContentUnavailableView(
                    "Проект не найден",
                    systemImage: "shippingbox",
                    description: Text("Этот идентификатор больше не присутствует в списке проектов.")
                )
            }
        }
    }

    private func overviewCard(_ viewState: ProjectDetailViewState) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(viewState.title)
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    Text(viewState.stageSummary)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer(minLength: 0)

                Text(viewState.syncBadge.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(syncColor(viewState.syncBadge.tone))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        Capsule(style: .continuous)
                            .fill(syncColor(viewState.syncBadge.tone).opacity(0.12))
                    )
            }

            Text(viewState.note)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)

            Text(viewState.updatedAtText)
                .font(.footnote)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .appCard(padding: 22)
    }

    private func captureSection(_ viewState: ProjectDetailViewState) -> some View {
        return detailSection(title: "Сводка замера") {
            ForEach(viewState.captureItems) { item in
                DetailRow(title: item.title, value: item.value)
            }
        }
    }

    private func scanActionCard(_ viewState: ProjectDetailViewState) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Scan Room")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            Text(viewState.scanActionSummary)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            NavigationLink {
                ScanRoomView(projectID: viewState.projectID, store: store)
            } label: {
                HStack {
                    Label(
                        viewState.scanActionTitle,
                        systemImage: "sensor.tag.radiowaves.forward"
                    )
                    .font(.headline)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(Color.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(AppTheme.accentStrong)
                )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    @ViewBuilder
    private func editorActionCard(_ viewState: ProjectDetailViewState) -> some View {
        if viewState.canOpenEditor {
            VStack(alignment: .leading, spacing: 14) {
                Text("Ceiling Editor")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Text(viewState.editorActionSummary)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)

                NavigationLink {
                    CeilingEditorView(projectID: viewState.projectID, store: store)
                } label: {
                    HStack {
                        Label(viewState.editorActionTitle, systemImage: "square.on.circle")
                            .font(.headline)

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(AppTheme.accent)
                    )
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .appCard()
        }
    }

    @ViewBuilder
    private func snapshotSection(_ viewState: ProjectDetailViewState) -> some View {
        if let path = viewState.snapshotPath, let image = UIImage(contentsOfFile: path) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Последний снимок помещения")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)

                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                Text(viewState.snapshotFileName ?? URL(fileURLWithPath: path).lastPathComponent)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .appCard()
        }
    }

    private func estimateSection(_ viewState: ProjectDetailViewState) -> some View {
        return detailSection(title: "Предварительная смета") {
            ForEach(viewState.estimateItems) { item in
                DetailRow(title: item.title, value: item.value)
            }
        }
    }

    private func roadmapSection(_ viewState: ProjectDetailViewState) -> some View {
        detailSection(title: "Статус проекта") {
            ForEach(viewState.milestones) { milestone in
                MilestoneRow(title: milestone.title, isDone: milestone.isDone)
            }
        }
    }

    private func detailSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            VStack(alignment: .leading, spacing: 12) {
                content()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func syncColor(_ tone: ProjectBadgeTone) -> Color {
        switch tone {
        case .accent:
            return AppTheme.accent
        case .success:
            return AppTheme.success
        case .warning:
            return AppTheme.warning
        case .danger:
            return AppTheme.danger
        case .neutral:
            return AppTheme.textSecondary
        }
    }
}

private struct DetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(AppTheme.textSecondary)

            Spacer(minLength: 12)

            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(AppTheme.textPrimary)
        }
        .font(.subheadline)
    }
}

private struct MilestoneRow: View {
    let title: String
    let isDone: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundStyle(isDone ? AppTheme.success : AppTheme.textSecondary)

            Text(title)
                .foregroundStyle(AppTheme.textPrimary)
        }
        .font(.subheadline)
    }
}
