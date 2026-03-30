import SwiftUI

struct ProjectsView: View {
    @ObservedObject var store: ProjectStore

    private var viewState: ProjectsViewState {
        store.viewState
    }

    var body: some View {
        List {
            overviewSection
                .modifier(ProjectsListRowModifier(top: 8))

            syncCenterSection
                .modifier(ProjectsListRowModifier())

            projectsHeader
                .modifier(ProjectsListRowModifier(top: 4, bottom: 6))

            if viewState.showLoadingCard {
                loadingCard
                    .modifier(ProjectsListRowModifier(top: 0))
            } else if viewState.showEmptyCard {
                emptyCard
                    .modifier(ProjectsListRowModifier(top: 0))
            } else {
                ForEach(viewState.projectRows) { project in
                    Button {
                        store.send(.projectTapped(project.id))
                    } label: {
                        ProjectRowView(
                            model: project,
                            isHighlighted: viewState.highlightedProjectID == project.id
                        )
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .leading, allowsFullSwipe: false) {
                        Button {
                            store.send(.syncProjectTapped(project.id))
                        } label: {
                            Label(project.syncActionTitle, systemImage: project.syncActionSymbol)
                        }
                        .tint(AppTheme.accentStrong)
                        .disabled(project.isSyncing)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            store.send(.deleteProjectTapped(project.id))
                        } label: {
                            Label("Удалить", systemImage: "trash.fill")
                        }
                    }
                    .modifier(ProjectsListRowModifier(top: 0))
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AppTheme.canvas.ignoresSafeArea())
        .navigationTitle("Проекты")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(
            item: Binding(
                get: { viewState.selectedProjectID },
                set: { projectID in
                    if let projectID {
                        store.send(.projectTapped(projectID))
                    } else {
                        store.send(.detailDismissed)
                    }
                }
            )
        ) { projectID in
            ProjectDetailView(projectID: projectID, store: store)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    createProject()
                } label: {
                    Label("Новый замер", systemImage: "plus.circle.fill")
                }
            }
        }
        .task {
            store.send(.task)
        }
    }

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Проекты помещений")
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("Здесь собраны все объекты с быстрым переходом к замеру, контуру и плану потолка.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer(minLength: 0)

                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(AppTheme.accentStrong)
                    .frame(width: 48, height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(AppTheme.accent.opacity(0.12))
                    )
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ],
                spacing: 12
            ) {
                ForEach(viewState.overviewMetrics) { metric in
                    MetricCard(
                        title: metric.title,
                        value: metric.value,
                        caption: metric.caption
                    )
                }
            }

            if let statusMessage = viewState.statusMessage {
                Text(statusMessage)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.accentStrong)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(AppTheme.accent.opacity(0.12))
                    )
            }
        }
        .appCard(padding: 20)
    }

    private var syncCenterSection: some View {
        let syncCenter = viewState.syncCenter

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(syncCenter.title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    Text(syncCenter.statusLine)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer(minLength: 0)

                Image(systemName: "icloud.and.arrow.up.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(AppTheme.accentStrong)
                    .frame(width: 44, height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(AppTheme.accent.opacity(0.12))
                    )
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10),
                    GridItem(.flexible(), spacing: 10)
                ],
                spacing: 10
            ) {
                ForEach(syncCenter.metrics) { metric in
                    SyncMetricPill(metric: metric)
                }
            }

            HStack(spacing: 10) {
                Button {
                    store.send(.syncAllTapped)
                } label: {
                    Label(syncCenter.primaryActionTitle, systemImage: "arrow.up.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(syncCenter.isPrimaryActionDisabled ? AppTheme.textSecondary : Color.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(syncCenter.isPrimaryActionDisabled ? AppTheme.surfaceMuted : AppTheme.accentStrong)
                        )
                }
                .buttonStyle(.plain)
                .disabled(syncCenter.isPrimaryActionDisabled)

                if let secondaryActionTitle = syncCenter.secondaryActionTitle {
                    Button {
                        store.send(.retryFailedSyncTapped)
                    } label: {
                        Label(secondaryActionTitle, systemImage: "arrow.clockwise.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .foregroundStyle(syncCenter.isSecondaryActionDisabled ? AppTheme.textSecondary : AppTheme.danger)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(syncCenter.isSecondaryActionDisabled ? AppTheme.surfaceMuted : AppTheme.danger.opacity(0.12))
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(syncCenter.isSecondaryActionDisabled)
                }
            }

            if let footerText = syncCenter.footerText {
                Text(footerText)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .appCard()
    }

    private var projectsHeader: some View {
        HStack {
            Text("Локальные проекты")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            Spacer()

            Text(viewState.projectsCountText)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
        }
    }

    private var loadingCard: some View {
        HStack(spacing: 14) {
            ProgressView()
            Text("Загружаем проекты и обновляем сводку по списку.")
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Пока нет проектов")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            Text("Создайте первый проект и отсюда же начните замер помещения.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            Button {
                createProject()
            } label: {
                Label("Создать проект", systemImage: "plus.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(AppTheme.accentStrong)
                    )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func createProject() {
        store.send(.createProjectTapped)
    }
}

private struct ProjectsListRowModifier: ViewModifier {
    let top: CGFloat
    let bottom: CGFloat

    init(top: CGFloat = 12, bottom: CGFloat = 0) {
        self.top = top
        self.bottom = bottom
    }

    func body(content: Content) -> some View {
        content
            .listRowInsets(EdgeInsets(top: top, leading: 20, bottom: bottom, trailing: 20))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.textSecondary)

            Text(value)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(AppTheme.textPrimary)

            Text(caption)
                .font(.footnote)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }
}

private struct SyncMetricPill: View {
    let metric: SyncCenterMetricViewData

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(metric.title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            Text(metric.value)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(foregroundColor)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(backgroundColor)
        )
    }

    private var foregroundColor: Color {
        switch metric.tone {
        case .accent:
            return AppTheme.accentStrong
        case .success:
            return AppTheme.success
        case .warning:
            return AppTheme.warning
        case .danger:
            return AppTheme.danger
        case .neutral:
            return AppTheme.textPrimary
        }
    }

    private var backgroundColor: Color {
        switch metric.tone {
        case .accent:
            return AppTheme.accent.opacity(0.12)
        case .success:
            return AppTheme.success.opacity(0.12)
        case .warning:
            return AppTheme.warning.opacity(0.12)
        case .danger:
            return AppTheme.danger.opacity(0.12)
        case .neutral:
            return AppTheme.surfaceMuted
        }
    }
}
