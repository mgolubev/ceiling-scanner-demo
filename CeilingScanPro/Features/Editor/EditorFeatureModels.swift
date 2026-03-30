import Foundation

struct EditorFeatureState: Equatable {
    let projectID: Project.ID
    var hasStarted = false
    var hasInitializedDraft = false
    var project: Project?
    var fixtures: [CeilingFixture] = []
    var selectedFixtureID: CeilingFixture.ID?
}

enum EditorFeatureAction {
    case task
    case projectLoaded(Project?)
    case fixtureTapped(CeilingFixture.ID)
    case addFixtureTapped(CeilingFixtureType)
    case fixtureDragged(CeilingFixture.ID, CeilingContourPoint)
    case selectedFixtureTypeChanged(CeilingFixtureType)
    case selectedFixtureSpanChanged(Double)
    case selectedFixtureRotationChanged(Double)
    case selectedFixtureDropHeightChanged(Double)
    case deleteSelectedFixtureTapped
    case saveTapped
}

struct CeilingEditorViewState: Equatable {
    let content: CeilingEditorContentViewData?
    let unavailableTitle: String
    let unavailableSystemImage: String
    let unavailableDescription: String

    init(state: EditorFeatureState) {
        if state.project == nil {
            self.content = nil
            self.unavailableTitle = "Проект не найден"
            self.unavailableSystemImage = "shippingbox"
            self.unavailableDescription = "Этот проект больше не доступен в локальном списке."
            return
        }

        guard let project = state.project, let contour = project.ceilingContour else {
            self.content = nil
            self.unavailableTitle = "Контур потолка еще не готов"
            self.unavailableSystemImage = "square.on.circle"
            self.unavailableDescription = "Сначала сохраните live capture с анализом mesh или подготовленный контур."
            return
        }

        self.content = CeilingEditorContentViewData(
            project: project,
            contour: contour,
            fixtures: state.fixtures,
            selectedFixtureID: state.selectedFixtureID
        )
        self.unavailableTitle = ""
        self.unavailableSystemImage = ""
        self.unavailableDescription = ""
    }
}

struct CeilingEditorContentViewData: Equatable {
    let navigationTitle: String
    let overview: CeilingEditorOverviewViewData
    let contour: CeilingContour
    let paletteItems: [CeilingEditorPaletteItemViewData]
    let canvasFixtures: [CeilingEditorCanvasFixtureViewData]
    let inspector: CeilingEditorInspectorViewData
    let saveSection: CeilingEditorSaveViewData
    let metrics: [CeilingEditorMetricViewData]

    init(
        project: Project,
        contour: CeilingContour,
        fixtures: [CeilingFixture],
        selectedFixtureID: CeilingFixture.ID?
    ) {
        let currentSummary = fixtures.layoutSummary
        let currentEstimate = fixtures.isEmpty
            ? EstimateSnapshot.preliminary(from: project.captureSummary)
            : EstimateSnapshot.preliminary(from: project.captureSummary, fixtures: fixtures)
        let selectedFixture = fixtures.first { $0.id == selectedFixtureID }

        self.navigationTitle = "Ceiling Editor"
        self.overview = CeilingEditorOverviewViewData(
            title: project.title,
            summary: "Editor использует 2D contour потолка и позволяет собрать ceiling plan из нескольких типов элементов. Любой сохраненный layout сразу влияет на смету проекта.",
            contourSourceText: "Источник контура: \(contour.source.title)",
            savedLayoutText: project.layoutSummary.isEmpty
                ? "Сохраненного ceiling plan пока нет"
                : "Сохраненный plan: \(project.layoutSummary.statusLine)"
        )
        self.contour = contour
        self.paletteItems = CeilingFixtureType.allCases.map { type in
            let style = EditorFixtureStyle.forType(type)
            return CeilingEditorPaletteItemViewData(
                id: type.rawValue,
                type: type,
                title: type.title,
                subtitle: type.shortTitle,
                iconName: style.iconName,
                tone: style.tone
            )
        }
        self.canvasFixtures = fixtures.map { fixture in
            let style = EditorFixtureStyle.forType(fixture.type)
            return CeilingEditorCanvasFixtureViewData(
                id: fixture.id,
                type: fixture.type,
                position: fixture.position,
                span: fixture.span,
                rotationDegrees: fixture.rotationDegrees,
                dropHeight: fixture.dropHeight,
                tone: style.tone,
                isSelected: fixture.id == selectedFixtureID
            )
        }
        self.inspector = CeilingEditorInspectorViewData(
            fixtureChips: fixtures.enumerated().map { index, fixture in
                let style = EditorFixtureStyle.forType(fixture.type)
                return CeilingEditorFixtureChipViewData(
                    id: fixture.id,
                    title: "\(fixture.type.shortTitle) \(index + 1)",
                    iconName: style.iconName,
                    tone: style.tone,
                    isSelected: fixture.id == selectedFixtureID
                )
            },
            emptyStateText: fixtures.isEmpty ? "План пока пуст. Добавь первый элемент из палитры выше." : nil,
            selectedFixture: selectedFixture.map {
                CeilingEditorSelectedFixtureViewData(
                    fixture: $0
                )
            }
        )
        self.saveSection = CeilingEditorSaveViewData(
            title: "Сохранение",
            summary: currentSummary.isEmpty
                ? "Можно сохранить пустой plan и оставить только contour. Если элементы уже размещены, смета будет считаться по их реальному составу."
                : "К сохранению готов ceiling plan: \(currentSummary.statusLine). После сохранения экран проекта и смета обновятся автоматически.",
            buttonTitle: "Сохранить ceiling plan",
            elementCountText: currentSummary.isEmpty ? "0" : "\(currentSummary.totalElements)",
            savedPlanText: project.layoutSummary.isEmpty
                ? nil
                : "Сейчас в проекте сохранено: \(project.layoutSummary.statusLine)"
        )

        var metrics = [
            CeilingEditorMetricViewData(
                id: "area",
                title: "Площадь по contour",
                value: AppFormatting.area(contour.area)
            ),
            CeilingEditorMetricViewData(
                id: "perimeter",
                title: "Периметр по contour",
                value: AppFormatting.length(contour.perimeter)
            ),
            CeilingEditorMetricViewData(
                id: "height",
                title: "Высота",
                value: AppFormatting.height(contour.ceilingHeight)
            ),
            CeilingEditorMetricViewData(
                id: "lightPoints",
                title: "Целевые световые точки",
                value: "\(project.captureSummary.lightPoints)"
            ),
            CeilingEditorMetricViewData(
                id: "totalElements",
                title: "Элементов в текущем plan",
                value: "\(currentSummary.totalElements)"
            ),
            CeilingEditorMetricViewData(
                id: "lights",
                title: "Светильники",
                value: "\(currentSummary.lights)"
            )
        ]

        if currentSummary.vents > 0 {
            metrics.append(
                CeilingEditorMetricViewData(
                    id: "vents",
                    title: "Vent",
                    value: "\(currentSummary.vents)"
                )
            )
        }

        if currentSummary.lineLights > 0 {
            metrics.append(
                CeilingEditorMetricViewData(
                    id: "lineLights",
                    title: "Line light",
                    value: "\(currentSummary.lineLights)"
                )
            )
            metrics.append(
                CeilingEditorMetricViewData(
                    id: "lineLightLength",
                    title: "Суммарная длина line light",
                    value: AppFormatting.length(currentSummary.lineLightLength)
                )
            )
        }

        if currentSummary.levelDrops > 0 {
            metrics.append(
                CeilingEditorMetricViewData(
                    id: "levelDrops",
                    title: "Понижения уровня",
                    value: "\(currentSummary.levelDrops)"
                )
            )
            metrics.append(
                CeilingEditorMetricViewData(
                    id: "dropZoneLength",
                    title: "Ширина drop zones",
                    value: AppFormatting.length(currentSummary.dropZoneLength)
                )
            )
            metrics.append(
                CeilingEditorMetricViewData(
                    id: "averageDropHeight",
                    title: "Среднее понижение",
                    value: AppFormatting.height(currentSummary.averageDropHeight)
                )
            )
        }

        metrics.append(
            CeilingEditorMetricViewData(
                id: "estimate",
                title: "Расчет по текущему plan",
                value: AppFormatting.currency(currentEstimate.totalPrice)
            )
        )
        metrics.append(
            CeilingEditorMetricViewData(
                id: "segments",
                title: "Сегменты",
                value: "\(contour.points.count)"
            )
        )
        self.metrics = metrics
    }
}

struct CeilingEditorOverviewViewData: Equatable {
    let title: String
    let summary: String
    let contourSourceText: String
    let savedLayoutText: String
}

struct CeilingEditorPaletteItemViewData: Identifiable, Equatable {
    let id: String
    let type: CeilingFixtureType
    let title: String
    let subtitle: String
    let iconName: String
    let tone: ProjectBadgeTone
}

struct CeilingEditorCanvasFixtureViewData: Identifiable, Equatable {
    let id: CeilingFixture.ID
    let type: CeilingFixtureType
    let position: CeilingContourPoint
    let span: Double
    let rotationDegrees: Double
    let dropHeight: Double
    let tone: ProjectBadgeTone
    let isSelected: Bool
}

struct CeilingEditorInspectorViewData: Equatable {
    let fixtureChips: [CeilingEditorFixtureChipViewData]
    let emptyStateText: String?
    let selectedFixture: CeilingEditorSelectedFixtureViewData?
}

struct CeilingEditorFixtureChipViewData: Identifiable, Equatable {
    let id: CeilingFixture.ID
    let title: String
    let iconName: String
    let tone: ProjectBadgeTone
    let isSelected: Bool
}

struct CeilingEditorSelectedFixtureViewData: Equatable {
    let type: CeilingFixtureType
    let typeOptions: [CeilingEditorTypeOptionViewData]
    let typeTitle: String
    let positionText: String
    let costText: String
    let spanControl: CeilingEditorStepperViewData?
    let rotationControl: CeilingEditorStepperViewData?
    let dropHeightControl: CeilingEditorStepperViewData?

    init(fixture: CeilingFixture) {
        self.type = fixture.type
        self.typeOptions = CeilingFixtureType.allCases.map {
            CeilingEditorTypeOptionViewData(id: $0.rawValue, type: $0, title: $0.title)
        }
        self.typeTitle = fixture.type.title
        self.positionText = "\(EditorFeatureFormatting.coordinate(fixture.position.x)), \(EditorFeatureFormatting.coordinate(fixture.position.y)) м"
        self.costText = AppFormatting.currency(fixture.estimatedCost)

        if fixture.type == .lineLight || fixture.type == .levelDrop {
            self.spanControl = CeilingEditorStepperViewData(
                label: "\(fixture.type == .lineLight ? "Длина" : "Ширина зоны"): \(AppFormatting.length(fixture.span))",
                value: fixture.span,
                range: EditorFeatureFormatting.spanRange(for: fixture.type),
                step: 0.1
            )
        } else {
            self.spanControl = nil
        }

        if fixture.type.allowsRotation {
            self.rotationControl = CeilingEditorStepperViewData(
                label: "Поворот: \(Int(fixture.rotationDegrees))°",
                value: fixture.rotationDegrees,
                range: 0...165,
                step: 15
            )
        } else {
            self.rotationControl = nil
        }

        if fixture.type == .levelDrop {
            self.dropHeightControl = CeilingEditorStepperViewData(
                label: "Понижение: \(AppFormatting.height(fixture.dropHeight))",
                value: fixture.dropHeight,
                range: 0.05...0.40,
                step: 0.01
            )
        } else {
            self.dropHeightControl = nil
        }
    }
}

struct CeilingEditorTypeOptionViewData: Identifiable, Equatable {
    let id: String
    let type: CeilingFixtureType
    let title: String
}

struct CeilingEditorStepperViewData: Equatable {
    let label: String
    let value: Double
    let range: ClosedRange<Double>
    let step: Double
}

struct CeilingEditorSaveViewData: Equatable {
    let title: String
    let summary: String
    let buttonTitle: String
    let elementCountText: String
    let savedPlanText: String?
}

struct CeilingEditorMetricViewData: Identifiable, Equatable {
    let id: String
    let title: String
    let value: String
}

struct EditorFixtureStyle: Equatable {
    let iconName: String
    let tone: ProjectBadgeTone

    static func forType(_ type: CeilingFixtureType) -> EditorFixtureStyle {
        switch type {
        case .light:
            return EditorFixtureStyle(iconName: "lightbulb.fill", tone: .warning)
        case .vent:
            return EditorFixtureStyle(iconName: "wind", tone: .accent)
        case .lineLight:
            return EditorFixtureStyle(iconName: "rectangle.portrait.fill", tone: .success)
        case .levelDrop:
            return EditorFixtureStyle(iconName: "arrow.down.to.line.compact", tone: .danger)
        }
    }
}

enum EditorFeatureFormatting {
    static func spanRange(for type: CeilingFixtureType) -> ClosedRange<Double> {
        switch type {
        case .lineLight:
            return 0.8...4.0
        case .levelDrop:
            return 1.0...5.0
        case .light, .vent:
            return 0.2...1.0
        }
    }

    static func coordinate(_ value: Double) -> String {
        String(format: "%.2f", value)
    }
}
