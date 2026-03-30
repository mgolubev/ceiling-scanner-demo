import Foundation

struct Project: Identifiable, Hashable {
    let id: UUID
    var title: String
    var siteName: String
    var updatedAt: Date
    var stage: ProjectStage
    var syncStatus: SyncStatus
    var captureSummary: RoomCaptureSummary
    var ceilingContour: CeilingContour?
    var fixtures: [CeilingFixture]
    var captureSnapshotPath: String?
    var estimate: EstimateSnapshot
    var note: String
}

enum ProjectStage: String, Codable, Hashable, CaseIterable {
    case draft
    case scanned
    case layout
    case estimated

    var title: String {
        switch self {
        case .draft:
            return "Подготовка"
        case .scanned:
            return "Скан готов"
        case .layout:
            return "Контур"
        case .estimated:
            return "Расчет"
        }
    }

    var summary: String {
        switch self {
        case .draft:
            return "Проект создан и ждет замера."
        case .scanned:
            return "Снимок и базовая геометрия сохранены."
        case .layout:
            return "Контур потолка готов, можно переходить к разметке в editor."
        case .estimated:
            return "Предварительный расчет сформирован и готов к уточнению."
        }
    }
}

enum SyncStatus: String, Codable, Hashable, CaseIterable {
    case localOnly
    case pending
    case synced
    case failed

    var title: String {
        switch self {
        case .localOnly:
            return "На устройстве"
        case .pending:
            return "Есть изменения"
        case .synced:
            return "Синхронизирован"
        case .failed:
            return "Ошибка синка"
        }
    }
}

struct RoomCaptureSummary: Hashable, Codable {
    var area: Double
    var perimeter: Double
    var height: Double
    var wallSegments: Int
    var lightPoints: Int

    static let empty = RoomCaptureSummary(
        area: 0,
        perimeter: 0,
        height: 0,
        wallSegments: 0,
        lightPoints: 0
    )
}

struct CeilingContourPoint: Hashable, Codable {
    var x: Double
    var y: Double
}

enum CeilingFixtureType: String, Hashable, Codable, CaseIterable {
    case light
    case vent
    case lineLight
    case levelDrop

    var title: String {
        switch self {
        case .light:
            return "Светильник"
        case .vent:
            return "Вентиляция"
        case .lineLight:
            return "Line light"
        case .levelDrop:
            return "Понижение уровня"
        }
    }

    var shortTitle: String {
        switch self {
        case .light:
            return "Свет"
        case .vent:
            return "Vent"
        case .lineLight:
            return "Line"
        case .levelDrop:
            return "Уровень"
        }
    }

    var basePrice: Double {
        switch self {
        case .light:
            return 950
        case .vent:
            return 1_850
        case .lineLight:
            return 2_400
        case .levelDrop:
            return 5_400
        }
    }

    var defaultSpan: Double {
        switch self {
        case .light:
            return 0.24
        case .vent:
            return 0.36
        case .lineLight:
            return 1.6
        case .levelDrop:
            return 2.2
        }
    }

    var defaultDropHeight: Double {
        switch self {
        case .levelDrop:
            return 0.12
        case .light, .vent, .lineLight:
            return 0
        }
    }

    var allowsRotation: Bool {
        switch self {
        case .lineLight:
            return true
        case .light, .vent, .levelDrop:
            return false
        }
    }

    func estimatedCost(for fixture: CeilingFixture) -> Double {
        switch self {
        case .light:
            return basePrice
        case .vent:
            return basePrice + fixture.span * 480
        case .lineLight:
            return basePrice + fixture.span * 1_650
        case .levelDrop:
            return basePrice + fixture.span * 1_950 + fixture.dropHeight * 18_000
        }
    }
}

struct CeilingFixture: Identifiable, Hashable, Codable {
    let id: UUID
    var type: CeilingFixtureType
    var position: CeilingContourPoint
    var span: Double
    var rotationDegrees: Double
    var dropHeight: Double

    init(
        id: UUID = UUID(),
        type: CeilingFixtureType = .light,
        position: CeilingContourPoint,
        span: Double? = nil,
        rotationDegrees: Double = 0,
        dropHeight: Double? = nil
    ) {
        self.id = id
        self.type = type
        self.position = position
        self.span = span ?? type.defaultSpan
        self.rotationDegrees = type.allowsRotation ? rotationDegrees : 0
        self.dropHeight = dropHeight ?? type.defaultDropHeight
    }

    mutating func applyDefaultsForCurrentType() {
        span = type.defaultSpan
        dropHeight = type.defaultDropHeight
        if !type.allowsRotation {
            rotationDegrees = 0
        }
    }

    var estimatedCost: Double {
        type.estimatedCost(for: self)
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case type
        case position
        case span
        case rotationDegrees
        case dropHeight
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedType = try container.decodeIfPresent(CeilingFixtureType.self, forKey: .type) ?? .light

        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.type = decodedType
        self.position = try container.decode(CeilingContourPoint.self, forKey: .position)
        self.span = try container.decodeIfPresent(Double.self, forKey: .span) ?? decodedType.defaultSpan
        self.rotationDegrees = try container.decodeIfPresent(Double.self, forKey: .rotationDegrees) ?? 0
        self.dropHeight = try container.decodeIfPresent(Double.self, forKey: .dropHeight) ?? decodedType.defaultDropHeight

        if !decodedType.allowsRotation {
            self.rotationDegrees = 0
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try container.encode(position, forKey: .position)
        try container.encode(span, forKey: .span)
        try container.encode(rotationDegrees, forKey: .rotationDegrees)
        try container.encode(dropHeight, forKey: .dropHeight)
    }
}

struct CeilingLayoutSummary: Hashable {
    var lights = 0
    var vents = 0
    var lineLights = 0
    var levelDrops = 0
    var lineLightLength = 0.0
    var dropZoneLength = 0.0
    var totalDropHeight = 0.0

    var totalElements: Int {
        lights + vents + lineLights + levelDrops
    }

    var averageDropHeight: Double {
        guard levelDrops > 0 else {
            return 0
        }
        return totalDropHeight / Double(levelDrops)
    }

    var isEmpty: Bool {
        totalElements == 0
    }

    var statusLine: String {
        let parts = [
            lights > 0 ? "свет \(lights)" : nil,
            vents > 0 ? "vent \(vents)" : nil,
            lineLights > 0 ? "line light \(lineLights)" : nil,
            levelDrops > 0 ? "понижение \(levelDrops)" : nil
        ].compactMap { $0 }

        if parts.isEmpty {
            return "элементы не размещены"
        }

        return parts.joined(separator: ", ")
    }
}

extension Array where Element == CeilingFixture {
    var layoutSummary: CeilingLayoutSummary {
        reduce(into: CeilingLayoutSummary()) { summary, fixture in
            switch fixture.type {
            case .light:
                summary.lights += 1
            case .vent:
                summary.vents += 1
            case .lineLight:
                summary.lineLights += 1
                summary.lineLightLength += fixture.span
            case .levelDrop:
                summary.levelDrops += 1
                summary.dropZoneLength += fixture.span
                summary.totalDropHeight += fixture.dropHeight
            }
        }
    }

    var totalElementCost: Double {
        reduce(0) { partialResult, fixture in
            partialResult + fixture.estimatedCost
        }
    }
}

enum CeilingContourSource: String, Hashable, Codable {
    case mesh
    case demo

    var title: String {
        switch self {
        case .mesh:
            return "ARMeshAnchor"
        case .demo:
            return "Подготовленный контур"
        }
    }
}

struct CeilingContour: Hashable, Codable {
    var points: [CeilingContourPoint]
    var source: CeilingContourSource
    var floorElevation: Double
    var ceilingElevation: Double
    var sampledAnchorCount: Int

    var area: Double {
        guard points.count >= 3 else {
            return 0
        }

        var total = 0.0
        for index in points.indices {
            let current = points[index]
            let next = points[(index + 1) % points.count]
            total += (current.x * next.y) - (next.x * current.y)
        }
        return abs(total) / 2
    }

    var perimeter: Double {
        guard points.count >= 2 else {
            return 0
        }

        var total = 0.0
        for index in points.indices {
            let current = points[index]
            let next = points[(index + 1) % points.count]
            total += hypot(next.x - current.x, next.y - current.y)
        }
        return total
    }

    var ceilingHeight: Double {
        max(ceilingElevation - floorElevation, 0)
    }

    var bounds: ContourBounds {
        let xs = points.map(\.x)
        let ys = points.map(\.y)
        return ContourBounds(
            minX: xs.min() ?? 0,
            maxX: xs.max() ?? 0,
            minY: ys.min() ?? 0,
            maxY: ys.max() ?? 0
        )
    }

    func contains(_ point: CeilingContourPoint) -> Bool {
        guard points.count >= 3 else {
            return false
        }

        var contains = false
        for index in points.indices {
            let a = points[index]
            let b = points[(index + 1) % points.count]

            let intersects = ((a.y > point.y) != (b.y > point.y))
                && (
                    point.x
                    < ((b.x - a.x) * (point.y - a.y) / ((b.y - a.y) == 0 ? .leastNonzeroMagnitude : (b.y - a.y)) + a.x)
                )

            if intersects {
                contains.toggle()
            }
        }

        return contains
    }

    func suggestedLightPoints(count: Int) -> [CeilingContourPoint] {
        guard count > 0 else {
            return []
        }

        let bounds = bounds
        let columns = max(2, Int(ceil(sqrt(Double(count)))))
        let rows = max(2, Int(ceil(Double(count) / Double(columns))))

        var results: [CeilingContourPoint] = []

        for row in 0..<rows {
            for column in 0..<columns {
                let x = bounds.minX + (Double(column) + 0.5) * bounds.width / Double(columns)
                let y = bounds.minY + (Double(row) + 0.5) * bounds.height / Double(rows)
                let point = CeilingContourPoint(x: x, y: y)
                if contains(point) {
                    results.append(point)
                    if results.count == count {
                        return results
                    }
                }
            }
        }

        return Array(results.prefix(count))
    }

    func suggestedFixtures(count: Int) -> [CeilingFixture] {
        suggestedLightPoints(count: count).map {
            CeilingFixture(position: $0)
        }
    }

    static func demoRectangle(width: Double, depth: Double, height: Double = 2.8) -> CeilingContour {
        CeilingContour(
            points: [
                CeilingContourPoint(x: -width / 2, y: -depth / 2),
                CeilingContourPoint(x: width / 2, y: -depth / 2),
                CeilingContourPoint(x: width / 2, y: depth / 2),
                CeilingContourPoint(x: -width / 2, y: depth / 2)
            ],
            source: .demo,
            floorElevation: 0,
            ceilingElevation: height,
            sampledAnchorCount: 0
        )
    }
}

struct ContourBounds: Hashable {
    var minX: Double
    var maxX: Double
    var minY: Double
    var maxY: Double

    var width: Double {
        max(maxX - minX, 0.01)
    }

    var height: Double {
        max(maxY - minY, 0.01)
    }
}

struct EstimateSnapshot: Hashable, Codable {
    var materialArea: Double
    var profileLength: Double
    var fixturesCount: Int
    var totalPrice: Double

    static let empty = EstimateSnapshot(
        materialArea: 0,
        profileLength: 0,
        fixturesCount: 0,
        totalPrice: 0
    )
}

extension EstimateSnapshot {
    static func preliminary(
        area: Double,
        perimeter: Double,
        fixtureCount: Int
    ) -> EstimateSnapshot {
        let materialArea = area * 1.06
        let profileLength = perimeter * 1.04
        let baseCeilingCost = area * 2_100
        let profileCost = perimeter * 340
        let fixturesCost = Double(fixtureCount) * CeilingFixtureType.light.basePrice

        return EstimateSnapshot(
            materialArea: materialArea,
            profileLength: profileLength,
            fixturesCount: fixtureCount,
            totalPrice: baseCeilingCost + profileCost + fixturesCost
        )
    }

    static func preliminary(
        area: Double,
        perimeter: Double,
        fixtures: [CeilingFixture]
    ) -> EstimateSnapshot {
        guard !fixtures.isEmpty else {
            return preliminary(area: area, perimeter: perimeter, fixtureCount: 0)
        }

        let layoutSummary = fixtures.layoutSummary
        let materialArea = area * (1.06 + Double(layoutSummary.levelDrops) * 0.015)
        let profileLength = perimeter * 1.04 + layoutSummary.dropZoneLength * 0.6
        let baseCeilingCost = area * 2_100
        let profileCost = profileLength * 340
        let fixturesCost = fixtures.totalElementCost

        return EstimateSnapshot(
            materialArea: materialArea,
            profileLength: profileLength,
            fixturesCount: fixtures.count,
            totalPrice: baseCeilingCost + profileCost + fixturesCost
        )
    }

    static func preliminary(
        from capture: RoomCaptureSummary,
        fixtureCount: Int? = nil
    ) -> EstimateSnapshot {
        preliminary(
            area: capture.area,
            perimeter: capture.perimeter,
            fixtureCount: fixtureCount ?? capture.lightPoints
        )
    }

    static func preliminary(
        from capture: RoomCaptureSummary,
        fixtures: [CeilingFixture]
    ) -> EstimateSnapshot {
        guard !fixtures.isEmpty else {
            return preliminary(from: capture)
        }

        return preliminary(
            area: capture.area,
            perimeter: capture.perimeter,
            fixtures: fixtures
        )
    }
}

extension Project {
    var layoutSummary: CeilingLayoutSummary {
        fixtures.layoutSummary
    }

    var configuredFixtureCount: Int {
        fixtures.isEmpty ? captureSummary.lightPoints : layoutSummary.totalElements
    }

    static var demoProjects: [Project] {
        let kitchenContour = CeilingContour.demoRectangle(width: 5.4, depth: 4.4)
        let kitchenSuggested = kitchenContour.suggestedLightPoints(count: 7)
        let kitchenFixtures = [
            CeilingFixture(type: .light, position: kitchenSuggested[0]),
            CeilingFixture(type: .light, position: kitchenSuggested[1]),
            CeilingFixture(type: .light, position: kitchenSuggested[2]),
            CeilingFixture(type: .light, position: kitchenSuggested[3]),
            CeilingFixture(type: .light, position: kitchenSuggested[4]),
            CeilingFixture(type: .vent, position: kitchenSuggested[5]),
            CeilingFixture(type: .lineLight, position: kitchenSuggested[6], span: 1.8, rotationDegrees: 90)
        ]
        let showroomContour = CeilingContour.demoRectangle(width: 6.2, depth: 5.0, height: 3.15)
        let showroomSuggested = showroomContour.suggestedLightPoints(count: 10)
        let showroomFixtures = [
            CeilingFixture(type: .light, position: showroomSuggested[0]),
            CeilingFixture(type: .light, position: showroomSuggested[1]),
            CeilingFixture(type: .light, position: showroomSuggested[2]),
            CeilingFixture(type: .light, position: showroomSuggested[3]),
            CeilingFixture(type: .light, position: showroomSuggested[4]),
            CeilingFixture(type: .light, position: showroomSuggested[5]),
            CeilingFixture(type: .vent, position: showroomSuggested[6]),
            CeilingFixture(type: .vent, position: showroomSuggested[7]),
            CeilingFixture(type: .lineLight, position: showroomSuggested[8], span: 2.4, rotationDegrees: 0),
            CeilingFixture(type: .levelDrop, position: showroomSuggested[9], span: 2.8, dropHeight: 0.14)
        ]

        return [
            Project(
                id: UUID(),
                title: "Потолок кухни-гостиной",
                siteName: "ЖК Север, секция B, кв. 42",
                updatedAt: .now.addingTimeInterval(-2_700),
                stage: .layout,
                syncStatus: .pending,
                captureSummary: RoomCaptureSummary(
                    area: 23.8,
                    perimeter: 19.4,
                    height: 2.84,
                    wallSegments: 6,
                    lightPoints: 7
                ),
                ceilingContour: kitchenContour,
                fixtures: kitchenFixtures,
                captureSnapshotPath: nil,
                estimate: EstimateSnapshot.preliminary(from: RoomCaptureSummary(
                    area: 23.8,
                    perimeter: 19.4,
                    height: 2.84,
                    wallSegments: 6,
                    lightPoints: 7
                ), fixtures: kitchenFixtures),
                note: "Контур потолка готов. В плане уже сохранены свет, vent и line light для расчета и согласования."
            ),
            Project(
                id: UUID(),
                title: "Шоурум натяжных потолков",
                siteName: "Про.Потолок Studio",
                updatedAt: .now.addingTimeInterval(-21_600),
                stage: .estimated,
                syncStatus: .localOnly,
                captureSummary: RoomCaptureSummary(
                    area: 31.2,
                    perimeter: 24.6,
                    height: 3.15,
                    wallSegments: 8,
                    lightPoints: 10
                ),
                ceilingContour: showroomContour,
                fixtures: showroomFixtures,
                captureSnapshotPath: nil,
                estimate: EstimateSnapshot.preliminary(from: RoomCaptureSummary(
                    area: 31.2,
                    perimeter: 24.6,
                    height: 3.15,
                    wallSegments: 8,
                    lightPoints: 10
                ), fixtures: showroomFixtures),
                note: "Проект с полноценным ceiling plan: свет, vent, line light и понижение уровня уже сохранены."
            ),
            Project(
                id: UUID(),
                title: "Переговорная",
                siteName: "Офис продаж, этаж 2",
                updatedAt: .now.addingTimeInterval(-86_400),
                stage: .draft,
                syncStatus: .localOnly,
                captureSummary: .empty,
                ceilingContour: nil,
                fixtures: [],
                captureSnapshotPath: nil,
                estimate: .empty,
                note: "Проект создан. Следующий шаг: скан комнаты и фиксация контура потолка."
            )
        ]
    }

    static func makeDraft(sequence: Int) -> Project {
        Project(
            id: UUID(),
            title: "Новый замер",
            siteName: "Объект \(sequence)",
            updatedAt: .now,
            stage: .draft,
            syncStatus: .localOnly,
            captureSummary: .empty,
            ceilingContour: nil,
            fixtures: [],
            captureSnapshotPath: nil,
            estimate: .empty,
            note: "Новый проект создан. Можно продолжать работу офлайн."
        )
    }

    func applyingRoomCapture(
        _ captureSummary: RoomCaptureSummary,
        note: String,
        snapshotPath: String? = nil,
        ceilingContour: CeilingContour? = nil
    ) -> Project {
        var project = self
        project.updatedAt = .now
        project.captureSummary = captureSummary
        project.ceilingContour = ceilingContour
        project.fixtures = []
        project.captureSnapshotPath = snapshotPath
        project.estimate = .preliminary(from: captureSummary)
        project.note = note

        if ceilingContour != nil {
            project.stage = .layout
        } else {
            project.stage = .scanned
        }

        if project.syncStatus != .localOnly {
            project.syncStatus = .pending
        }

        return project
    }

    func applyingLayout(
        fixtures: [CeilingFixture],
        note: String? = nil
    ) -> Project {
        var project = self
        project.updatedAt = .now
        project.fixtures = fixtures
        project.estimate = .preliminary(from: project.captureSummary, fixtures: fixtures)
        project.note = note ?? {
            if fixtures.isEmpty {
                return "Разметка потолка очищена. Остался сохраненный contour без элементов плана."
            }

            return "Ceiling plan сохранен: \(project.layoutSummary.statusLine)."
        }()

        if fixtures.isEmpty {
            project.stage = project.ceilingContour == nil ? .scanned : .layout
        } else {
            project.stage = .estimated
        }

        if project.syncStatus != .localOnly {
            project.syncStatus = .pending
        }

        return project
    }

    func applyingSyncStatus(_ syncStatus: SyncStatus) -> Project {
        var project = self
        project.syncStatus = syncStatus
        return project
    }
}
