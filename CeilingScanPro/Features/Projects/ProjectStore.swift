import Combine
import Foundation

@MainActor
final class ProjectStore: ObservableObject {
    @Published private(set) var state = ProjectsFeatureState()

    private let repository: any ProjectRepository
    private var cancellables = Set<AnyCancellable>()
    private var syncTasks: [Project.ID: Task<Void, Never>] = [:]

    init(repository: any ProjectRepository) {
        self.repository = repository
        bindRepository()
    }

    var viewState: ProjectsViewState {
        ProjectsViewState(state: state)
    }

    func send(_ action: ProjectsAction) {
        switch action {
        case .task:
            guard !state.hasLoaded else {
                return
            }

            state.hasLoaded = true
            state.isLoading = true
            repository.bootstrapIfNeeded()

        case .projectsUpdated(let projects):
            state.projects = projects
            state.isLoading = false
            state.syncInFlightProjectIDs = state.syncInFlightProjectIDs.intersection(Set(projects.map(\.id)))
            synchronizeSelection(with: projects)

            if projects.isEmpty {
                state.statusMessage = "Добавьте первый проект, чтобы начать работу с помещением."
            } else if state.statusMessage == nil {
                state.statusMessage = "Проекты и замеры сохраняются на устройстве. Сканирование и редактор доступны офлайн."
            }

        case .createProjectTapped:
            let project = repository.createProject()
            state.highlightedProjectID = project.id
            state.route = .detail(project.id)
            state.statusMessage = "Проект для объекта \"\(project.siteName)\" создан."

        case .projectTapped(let projectID):
            state.highlightedProjectID = projectID
            state.route = .detail(projectID)

        case .detailDismissed:
            state.route = nil

        case .syncAllTapped:
            startSync(for: state.projects.filter { shouldIncludeInSyncQueue($0) }.map(\.id))

        case .retryFailedSyncTapped:
            startSync(for: state.projects.filter { $0.syncStatus == .failed }.map(\.id))

        case .syncProjectTapped(let projectID):
            startSync(for: [projectID])

        case .deleteProjectTapped(let projectID):
            syncTasks[projectID]?.cancel()
            syncTasks.removeValue(forKey: projectID)
            state.syncInFlightProjectIDs.remove(projectID)

            guard let project = project(id: projectID), repository.deleteProject(id: projectID) else {
                state.statusMessage = "Не удалось удалить выбранный проект."
                return
            }

            state.statusMessage = "Проект \"\(project.title)\" удален."

        case let .roomCaptureSaved(projectID, captureSummary, note, snapshotPath, ceilingContour):
            guard let project = repository.saveRoomCapture(
                for: projectID,
                captureSummary: captureSummary,
                note: note,
                snapshotPath: snapshotPath,
                ceilingContour: ceilingContour
            ) else {
                state.statusMessage = "Не удалось сохранить замер для выбранного проекта."
                return
            }

            state.highlightedProjectID = project.id
            if snapshotPath != nil && ceilingContour != nil {
                state.statusMessage = "Снимок, contour и замер для объекта \"\(project.siteName)\" сохранены."
            } else if snapshotPath != nil {
                state.statusMessage = "Снимок и замер для объекта \"\(project.siteName)\" сохранены."
            } else if ceilingContour != nil {
                state.statusMessage = "Контур и замер для объекта \"\(project.siteName)\" сохранены."
            } else {
                state.statusMessage = "Замер для объекта \"\(project.siteName)\" сохранен."
            }

        case let .layoutSaved(projectID, fixtures):
            guard let project = repository.saveLayout(
                for: projectID,
                fixtures: fixtures
            ) else {
                state.statusMessage = "Не удалось сохранить разметку потолка."
                return
            }

            state.highlightedProjectID = project.id
            if project.layoutSummary.isEmpty {
                state.statusMessage = "План для объекта \"\(project.siteName)\" очищен. Сохранен только contour."
            } else {
                state.statusMessage = "Ceiling plan для объекта \"\(project.siteName)\" сохранен: \(project.layoutSummary.statusLine)."
            }
        }
    }

    func project(id: Project.ID) -> Project? {
        state.projects.first { $0.id == id }
    }

    func projectDetailViewState(id: Project.ID) -> ProjectDetailViewState? {
        project(id: id).map(ProjectDetailViewState.init)
    }

    private func bindRepository() {
        repository.projectsPublisher
            .sink { [weak self] projects in
                self?.send(.projectsUpdated(projects))
            }
            .store(in: &cancellables)
    }

    private func synchronizeSelection(with projects: [Project]) {
        let projectIDs = Set(projects.map(\.id))

        if let highlightedProjectID = state.highlightedProjectID,
           !projectIDs.contains(highlightedProjectID) {
            state.highlightedProjectID = projects.first?.id
        } else if state.highlightedProjectID == nil {
            state.highlightedProjectID = projects.first?.id
        }

        if let route = state.route, !projectIDs.contains(route.projectID) {
            state.route = nil
        }
    }

    private func shouldIncludeInSyncQueue(_ project: Project) -> Bool {
        project.syncStatus != .synced
    }

    private func startSync(for projectIDs: [Project.ID]) {
        let queuedProjectIDs = Array(
            Set(projectIDs).subtracting(state.syncInFlightProjectIDs)
        )
        let projectsToSync = queuedProjectIDs.compactMap(project(id:))

        guard !projectsToSync.isEmpty else {
            state.statusMessage = state.projects.isEmpty
                ? "Сначала создайте или сохраните проект, чтобы очередь синхронизации не была пустой."
                : "Все выбранные проекты уже синхронизируются или не требуют sync."
            return
        }

        for project in projectsToSync {
            state.syncInFlightProjectIDs.insert(project.id)
            _ = repository.updateSyncStatus(for: project.id, syncStatus: .pending)

            let task = Task { [weak self] in
                let duration = UInt64(700_000_000 + UInt64.random(in: 0...500_000_000))
                try? await Task.sleep(nanoseconds: duration)
                guard !Task.isCancelled else {
                    return
                }

                self?.completeSync(for: project)
            }

            syncTasks[project.id] = task
        }

        if projectsToSync.count == 1, let project = projectsToSync.first {
            state.statusMessage = "Проект \"\(project.title)\" добавлен в очередь синка."
        } else {
            state.statusMessage = "В очередь синка добавлено \(projectsToSync.count) проектов."
        }
    }

    private func completeSync(for project: Project) {
        syncTasks[project.id] = nil
        state.syncInFlightProjectIDs.remove(project.id)

        let didSucceed = syncPreflightPassed(for: project)
        let newStatus: SyncStatus = didSucceed ? .synced : .failed

        guard let updatedProject = repository.updateSyncStatus(for: project.id, syncStatus: newStatus) else {
            state.statusMessage = "Не удалось обновить sync status для проекта \"\(project.title)\"."
            return
        }

        if didSucceed {
            state.lastSyncAt = .now
            state.statusMessage = "Проект \"\(updatedProject.title)\" успешно синхронизирован."
        } else {
            state.statusMessage = "Проект \"\(updatedProject.title)\" не прошел sync preflight. Для сервера нужен сохраненный замер."
        }
    }

    private func syncPreflightPassed(for project: Project) -> Bool {
        project.captureSummary.area > 0
    }
}
