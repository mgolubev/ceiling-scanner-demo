import CoreData
import Foundation

extension ProjectEntity {
    @MainActor
    func update(from project: Project) {
        id = project.id
        title = project.title
        siteName = project.siteName
        updatedAt = project.updatedAt
        stageRawValue = project.stage.rawValue
        syncStatusRawValue = project.syncStatus.rawValue
        note = project.note
        snapshotPath = project.captureSnapshotPath
        ceilingContourJSON = project.ceilingContour.flatMap(Self.encodeContour(_:))
        fixturesJSON = Self.encodeFixtures(project.fixtures)

        captureArea = project.captureSummary.area
        capturePerimeter = project.captureSummary.perimeter
        captureHeight = project.captureSummary.height
        wallSegments = Int64(project.captureSummary.wallSegments)
        lightPoints = Int64(project.captureSummary.lightPoints)

        materialArea = project.estimate.materialArea
        profileLength = project.estimate.profileLength
        fixturesCount = Int64(project.estimate.fixturesCount)
        totalPrice = project.estimate.totalPrice
    }

    @MainActor
    func toDomain() -> Project {
        return Project(
            id: id ?? UUID(),
            title: title ?? "Новый замер",
            siteName: siteName ?? "Без адреса",
            updatedAt: updatedAt ?? .now,
            stage: ProjectStage(rawValue: stageRawValue ?? ProjectStage.draft.rawValue) ?? .draft,
            syncStatus: SyncStatus(rawValue: syncStatusRawValue ?? SyncStatus.localOnly.rawValue) ?? .localOnly,
            captureSummary: RoomCaptureSummary(
                area: captureArea,
                perimeter: capturePerimeter,
                height: captureHeight,
                wallSegments: Int(wallSegments),
                lightPoints: Int(lightPoints)
            ),
            ceilingContour: Self.decodeContour(from: ceilingContourJSON),
            fixtures: Self.decodeFixtures(from: fixturesJSON),
            captureSnapshotPath: snapshotPath,
            estimate: EstimateSnapshot(
                materialArea: materialArea,
                profileLength: profileLength,
                fixturesCount: Int(fixturesCount),
                totalPrice: totalPrice
            ),
            note: note ?? ""
        )
    }

    private static func encodeContour(_ contour: CeilingContour) -> String? {
        guard let data = try? JSONEncoder().encode(contour) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    private static func decodeContour(from json: String?) -> CeilingContour? {
        guard
            let json,
            let data = json.data(using: .utf8),
            let contour = try? JSONDecoder().decode(CeilingContour.self, from: data)
        else {
            return nil
        }

        return contour
    }

    private static func encodeFixtures(_ fixtures: [CeilingFixture]) -> String? {
        guard let data = try? JSONEncoder().encode(fixtures) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    private static func decodeFixtures(from json: String?) -> [CeilingFixture] {
        guard
            let json,
            let data = json.data(using: .utf8),
            let fixtures = try? JSONDecoder().decode([CeilingFixture].self, from: data)
        else {
            return []
        }

        return fixtures
    }
}
