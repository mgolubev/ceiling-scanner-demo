import Foundation

enum ProjectsRoute: Hashable {
    case detail(Project.ID)

    var projectID: Project.ID {
        switch self {
        case .detail(let projectID):
            return projectID
        }
    }
}

struct ProjectsFeatureState: Equatable {
    var projects: [Project] = []
    var isLoading = false
    var hasLoaded = false
    var highlightedProjectID: Project.ID?
    var route: ProjectsRoute?
    var statusMessage: String?
    var syncInFlightProjectIDs: Set<Project.ID> = []
    var lastSyncAt: Date?
}

struct ProjectsViewState: Equatable {
    let highlightedProjectID: Project.ID?
    let selectedProjectID: Project.ID?
    let statusMessage: String?
    let showLoadingCard: Bool
    let showEmptyCard: Bool
    let projectsCountText: String
    let overviewMetrics: [ProjectsOverviewMetric]
    let syncCenter: SyncCenterViewData
    let projectRows: [ProjectRowViewData]

    init(state: ProjectsFeatureState) {
        let draftCount = state.projects.filter { $0.stage == .draft }.count
        let contourCount = state.projects.filter { $0.ceilingContour != nil }.count
        let totalScannedArea = state.projects.reduce(0) { partialResult, project in
            partialResult + project.captureSummary.area
        }
        let queuedSyncCount = state.projects.filter { $0.syncStatus != .synced }.count
        let failedSyncCount = state.projects.filter { $0.syncStatus == .failed }.count
        let syncedProjectsCount = state.projects.filter { $0.syncStatus == .synced }.count
        let activeSyncCount = state.syncInFlightProjectIDs.count

        let statusLine: String
        if state.projects.isEmpty {
            statusLine = "Очередь синхронизации пока пуста. Сначала создайте первый проект."
        } else if activeSyncCount > 0 {
            statusLine = "Идет синхронизация изменений. Карточки проектов показывают активные операции в реальном времени."
        } else if failedSyncCount > 0 {
            statusLine = "Часть проектов не прошла sync preflight. Их можно повторить кнопкой ниже или свайпом по строке."
        } else if queuedSyncCount == 0 {
            statusLine = "Все изменения выгружены. Можно переходить в редактор или продолжать сканирование."
        } else {
            statusLine = "В очереди есть изменения по проектам: snapshot, contour и ceiling plan. Их можно отправить сразу всем списком."
        }

        self.highlightedProjectID = state.highlightedProjectID
        self.selectedProjectID = state.route?.projectID
        self.statusMessage = state.statusMessage
        self.showLoadingCard = state.isLoading && state.projects.isEmpty
        self.showEmptyCard = !state.isLoading && state.projects.isEmpty
        self.projectsCountText = "\(state.projects.count)"
        self.overviewMetrics = [
            ProjectsOverviewMetric(
                id: "projects",
                title: "Проектов",
                value: "\(state.projects.count)",
                caption: "в работе"
            ),
            ProjectsOverviewMetric(
                id: "drafts",
                title: "Новые",
                value: "\(draftCount)",
                caption: "ждут замера"
            ),
            ProjectsOverviewMetric(
                id: "contours",
                title: "С контуром",
                value: "\(contourCount)",
                caption: "готовы к планированию"
            ),
            ProjectsOverviewMetric(
                id: "area",
                title: "Площадь",
                value: AppFormatting.area(totalScannedArea),
                caption: "по сохраненным замерам"
            )
        ]
        self.syncCenter = SyncCenterViewData(
            title: "Sync Center",
            statusLine: statusLine,
            footerText: state.lastSyncAt.map { "Последняя успешная синхронизация: \(AppFormatting.timestamp($0))" },
            primaryActionTitle: activeSyncCount > 0 ? "Синк идет" : "Sync all",
            secondaryActionTitle: failedSyncCount > 0 ? "Retry failed" : nil,
            isPrimaryActionDisabled: state.projects.isEmpty || activeSyncCount > 0 || queuedSyncCount == 0,
            isSecondaryActionDisabled: failedSyncCount == 0 || activeSyncCount > 0,
            metrics: [
                SyncCenterMetricViewData(
                    id: "queued",
                    title: "В очереди",
                    value: "\(queuedSyncCount)",
                    tone: queuedSyncCount > 0 ? .accent : .neutral
                ),
                SyncCenterMetricViewData(
                    id: "active",
                    title: "Активно",
                    value: "\(activeSyncCount)",
                    tone: activeSyncCount > 0 ? .accent : .neutral
                ),
                SyncCenterMetricViewData(
                    id: "failed",
                    title: "Ошибки",
                    value: "\(failedSyncCount)",
                    tone: failedSyncCount > 0 ? .danger : .neutral
                ),
                SyncCenterMetricViewData(
                    id: "synced",
                    title: "Synced",
                    value: "\(syncedProjectsCount)",
                    tone: syncedProjectsCount > 0 ? .success : .neutral
                )
            ]
        )
        self.projectRows = state.projects.map {
            ProjectRowViewData(
                project: $0,
                isSyncing: state.syncInFlightProjectIDs.contains($0.id)
            )
        }
    }
}

enum ProjectsAction {
    case task
    case projectsUpdated([Project])
    case createProjectTapped
    case projectTapped(Project.ID)
    case detailDismissed
    case syncAllTapped
    case retryFailedSyncTapped
    case syncProjectTapped(Project.ID)
    case deleteProjectTapped(Project.ID)
    case roomCaptureSaved(Project.ID, RoomCaptureSummary, String, String?, CeilingContour?)
    case layoutSaved(Project.ID, [CeilingFixture])
}

struct ProjectsOverviewMetric: Identifiable, Equatable {
    let id: String
    let title: String
    let value: String
    let caption: String
}

struct SyncCenterViewData: Equatable {
    let title: String
    let statusLine: String
    let footerText: String?
    let primaryActionTitle: String
    let secondaryActionTitle: String?
    let isPrimaryActionDisabled: Bool
    let isSecondaryActionDisabled: Bool
    let metrics: [SyncCenterMetricViewData]
}

struct SyncCenterMetricViewData: Identifiable, Equatable {
    let id: String
    let title: String
    let value: String
    let tone: ProjectBadgeTone
}

struct ProjectDetailViewState: Equatable {
    let projectID: Project.ID
    let navigationTitle: String
    let title: String
    let stageSummary: String
    let syncBadge: ProjectBadgeViewData
    let note: String
    let updatedAtText: String
    let scanActionTitle: String
    let scanActionSummary: String
    let canOpenEditor: Bool
    let editorActionTitle: String
    let editorActionSummary: String
    let snapshotPath: String?
    let snapshotFileName: String?
    let captureItems: [ProjectDetailItemViewData]
    let estimateItems: [ProjectDetailItemViewData]
    let milestones: [ProjectMilestoneViewData]

    init(project: Project) {
        let layoutSummary = project.layoutSummary
        var captureItems = [
            ProjectDetailItemViewData(
                id: "area",
                title: "Площадь потолка",
                value: AppFormatting.area(project.captureSummary.area)
            ),
            ProjectDetailItemViewData(
                id: "perimeter",
                title: "Периметр",
                value: AppFormatting.length(project.captureSummary.perimeter)
            ),
            ProjectDetailItemViewData(
                id: "height",
                title: "Высота помещения",
                value: AppFormatting.height(project.captureSummary.height)
            ),
            ProjectDetailItemViewData(
                id: "walls",
                title: "Сегменты стен",
                value: "\(project.captureSummary.wallSegments)"
            ),
            ProjectDetailItemViewData(
                id: "lightPoints",
                title: "Целевые световые точки",
                value: "\(project.captureSummary.lightPoints)"
            )
        ]

        if !layoutSummary.isEmpty {
            captureItems.append(
                ProjectDetailItemViewData(
                    id: "layoutElements",
                    title: "Элементов в plan",
                    value: "\(layoutSummary.totalElements)"
                )
            )

            if layoutSummary.lights > 0 {
                captureItems.append(
                    ProjectDetailItemViewData(
                        id: "lights",
                        title: "Светильники",
                        value: "\(layoutSummary.lights)"
                    )
                )
            }

            if layoutSummary.vents > 0 {
                captureItems.append(
                    ProjectDetailItemViewData(
                        id: "vents",
                        title: "Vent",
                        value: "\(layoutSummary.vents)"
                    )
                )
            }

            if layoutSummary.lineLights > 0 {
                captureItems.append(
                    ProjectDetailItemViewData(
                        id: "lineLights",
                        title: "Line light",
                        value: "\(layoutSummary.lineLights)"
                    )
                )
                captureItems.append(
                    ProjectDetailItemViewData(
                        id: "lineLightLength",
                        title: "Длина line light",
                        value: AppFormatting.length(layoutSummary.lineLightLength)
                    )
                )
            }

            if layoutSummary.levelDrops > 0 {
                captureItems.append(
                    ProjectDetailItemViewData(
                        id: "levelDrops",
                        title: "Понижения уровня",
                        value: "\(layoutSummary.levelDrops)"
                    )
                )
                captureItems.append(
                    ProjectDetailItemViewData(
                        id: "averageDropHeight",
                        title: "Среднее понижение",
                        value: AppFormatting.height(layoutSummary.averageDropHeight)
                    )
                )
            }
        }

        if let contour = project.ceilingContour {
            captureItems.append(
                ProjectDetailItemViewData(
                    id: "contour",
                    title: "Контур",
                    value: "\(contour.points.count) вершин, \(contour.source.title)"
                )
            )
        }

        var estimateItems = [
            ProjectDetailItemViewData(
                id: "materialArea",
                title: "Материал",
                value: AppFormatting.area(project.estimate.materialArea)
            ),
            ProjectDetailItemViewData(
                id: "profileLength",
                title: "Профиль",
                value: AppFormatting.length(project.estimate.profileLength)
            ),
            ProjectDetailItemViewData(
                id: "fixturesCount",
                title: "Элементы plan",
                value: "\(project.estimate.fixturesCount)"
            )
        ]

        if !layoutSummary.isEmpty {
            estimateItems.append(
                ProjectDetailItemViewData(
                    id: "layoutSummary",
                    title: "Состав плана",
                    value: layoutSummary.statusLine
                )
            )
        }

        estimateItems.append(
            ProjectDetailItemViewData(
                id: "totalPrice",
                title: "Итого",
                value: AppFormatting.currency(project.estimate.totalPrice)
            )
        )

        self.projectID = project.id
        self.navigationTitle = project.siteName
        self.title = project.title
        self.stageSummary = project.stage.summary
        self.syncBadge = ProjectBadgeViewData(
            title: project.syncStatus.title,
            tone: Self.syncTone(for: project.syncStatus)
        )
        self.note = project.note
        self.updatedAtText = "Последнее обновление: \(AppFormatting.timestamp(project.updatedAt))"
        self.scanActionTitle = project.stage == .draft ? "Запустить замер" : "Открыть экран замера"
        self.scanActionSummary = "Для проекта доступны live AR scan и режим совместимости для устройств без LiDAR."
        self.canOpenEditor = project.ceilingContour != nil
        self.editorActionTitle = "Открыть editor"
        self.editorActionSummary = "В editor можно собрать ceiling plan со светом, vent, line light и понижением уровня. Любые изменения сразу влияют на расчет проекта."
        self.snapshotPath = project.captureSnapshotPath
        self.snapshotFileName = project.captureSnapshotPath.map { URL(fileURLWithPath: $0).lastPathComponent }
        self.captureItems = captureItems
        self.estimateItems = estimateItems
        self.milestones = [
            ProjectMilestoneViewData(
                id: "capture",
                title: "Скан комнаты и базовая геометрия",
                isDone: project.captureSummary.area > 0
            ),
            ProjectMilestoneViewData(
                id: "contour",
                title: "Контур потолка и editor",
                isDone: project.ceilingContour != nil || project.stage == .layout || project.stage == .estimated
            ),
            ProjectMilestoneViewData(
                id: "estimate",
                title: "Предварительный расчет",
                isDone: project.estimate.totalPrice > 0
            ),
            ProjectMilestoneViewData(
                id: "sync",
                title: "Серверная синхронизация",
                isDone: false
            )
        ]
    }

    private static func syncTone(for status: SyncStatus) -> ProjectBadgeTone {
        switch status {
        case .localOnly:
            return .warning
        case .pending:
            return .accent
        case .synced:
            return .success
        case .failed:
            return .danger
        }
    }
}

struct ProjectRowViewData: Identifiable, Equatable {
    let id: Project.ID
    let title: String
    let subtitle: String
    let note: String
    let stageBadge: ProjectBadgeViewData
    let syncBadge: ProjectBadgeViewData
    let readinessBadge: ProjectBadgeViewData
    let metrics: [ProjectMetricViewData]
    let updatedAtText: String
    let contour: CeilingContour?
    let fixtures: [CeilingFixture]
    let heightText: String
    let previewSourceText: String
    let isSyncing: Bool
    let syncActionTitle: String
    let syncActionSymbol: String

    init(project: Project, isSyncing: Bool) {
        self.id = project.id
        self.title = project.title
        self.subtitle = project.siteName
        self.note = project.note
        self.contour = project.ceilingContour
        self.fixtures = project.fixtures
        self.heightText = AppFormatting.height(project.captureSummary.height)
        self.previewSourceText = project.ceilingContour?.source.title ?? "Нужен scan"
        self.isSyncing = isSyncing
        self.stageBadge = ProjectBadgeViewData(
            title: project.stage.title,
            tone: Self.stageTone(for: project.stage)
        )
        self.syncBadge = isSyncing
            ? ProjectBadgeViewData(title: "Синк...", tone: .accent)
            : ProjectBadgeViewData(
                title: project.syncStatus.title,
                tone: Self.syncTone(for: project.syncStatus)
            )
        self.readinessBadge = Self.readinessBadge(for: project)
        self.metrics = [
            ProjectMetricViewData(
                title: "Площадь",
                value: AppFormatting.area(project.captureSummary.area)
            ),
            ProjectMetricViewData(
                title: "Периметр",
                value: AppFormatting.length(project.captureSummary.perimeter)
            ),
            ProjectMetricViewData(
                title: "Расчет",
                value: AppFormatting.currency(project.estimate.totalPrice)
            )
        ]
        self.updatedAtText = "Обновлен \(AppFormatting.timestamp(project.updatedAt))"

        switch project.syncStatus {
        case .failed:
            self.syncActionTitle = "Retry sync"
            self.syncActionSymbol = "arrow.clockwise.circle.fill"
        case .synced:
            self.syncActionTitle = "Resync"
            self.syncActionSymbol = "arrow.clockwise.circle.fill"
        case .localOnly, .pending:
            self.syncActionTitle = "Sync now"
            self.syncActionSymbol = "arrow.up.circle.fill"
        }
    }

    private static func stageTone(for stage: ProjectStage) -> ProjectBadgeTone {
        switch stage {
        case .draft:
            return .warning
        case .scanned:
            return .accent
        case .layout:
            return .accent
        case .estimated:
            return .success
        }
    }

    private static func syncTone(for status: SyncStatus) -> ProjectBadgeTone {
        switch status {
        case .localOnly:
            return .warning
        case .pending:
            return .accent
        case .synced:
            return .success
        case .failed:
            return .danger
        }
    }

    private static func readinessBadge(for project: Project) -> ProjectBadgeViewData {
        if project.syncStatus == .failed {
            return ProjectBadgeViewData(
                title: "Нужен retry sync",
                tone: .danger
            )
        }

        if project.stage == .draft {
            return ProjectBadgeViewData(
                title: "Ждет первый замер",
                tone: .warning
            )
        }

        if project.ceilingContour == nil {
            return ProjectBadgeViewData(
                title: "Скан сохранен, нужен contour",
                tone: .accent
            )
        }

        if project.layoutSummary.isEmpty {
            return ProjectBadgeViewData(
                title: "Contour готов, можно в editor",
                tone: .accent
            )
        }

        return ProjectBadgeViewData(
            title: "Есть ceiling plan и расчет",
            tone: .success
        )
    }
}

struct ProjectMetricViewData: Equatable {
    let title: String
    let value: String
}

struct ProjectDetailItemViewData: Identifiable, Equatable {
    let id: String
    let title: String
    let value: String
}

struct ProjectMilestoneViewData: Identifiable, Equatable {
    let id: String
    let title: String
    let isDone: Bool
}

struct ProjectBadgeViewData: Equatable {
    let title: String
    let tone: ProjectBadgeTone
}

enum ProjectBadgeTone: Equatable {
    case accent
    case success
    case warning
    case danger
    case neutral
}
