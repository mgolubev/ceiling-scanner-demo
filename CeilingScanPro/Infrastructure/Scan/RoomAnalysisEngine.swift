import ARKit
import Foundation
import simd

struct RoomAnalysisResult {
    let summary: RoomCaptureSummary
    let ceilingContour: CeilingContour
    let note: String
}

struct RoomAnalysisEngine {
    func analyze(frame: ARFrame) -> RoomAnalysisResult? {
        let meshAnchors = frame.anchors.compactMap { $0 as? ARMeshAnchor }
        guard !meshAnchors.isEmpty else {
            return nil
        }

        let worldPoints = sampleWorldPoints(from: meshAnchors)
        guard worldPoints.count >= 40 else {
            return nil
        }

        let yValues = worldPoints.map(\.y).sorted()
        let floorY = percentile(in: yValues, fraction: 0.08)
        let ceilingY = percentile(in: yValues, fraction: 0.94)
        let estimatedHeight = Double(ceilingY - floorY)

        guard estimatedHeight > 1.8 else {
            return nil
        }

        let ceilingTolerance = Float(max(0.08, min(0.18, estimatedHeight * 0.08)))
        let ceilingCandidates = worldPoints.filter { $0.y >= ceilingY - ceilingTolerance }
        let projectedPoints = uniqueProjectedPoints(from: ceilingCandidates)
        let hull = convexHull(projectedPoints)
        let simplifiedHull = simplifyHull(hull)

        guard simplifiedHull.count >= 4 else {
            return nil
        }

        let centeredContour = centerContour(simplifiedHull)
        let contour = CeilingContour(
            points: centeredContour,
            source: .mesh,
            floorElevation: Double(floorY),
            ceilingElevation: Double(ceilingY),
            sampledAnchorCount: meshAnchors.count
        )

        let summary = RoomCaptureSummary(
            area: contour.area,
            perimeter: contour.perimeter,
            height: contour.ceilingHeight,
            wallSegments: contour.points.count,
            lightPoints: max(4, Int(round(contour.area / 4.6)))
        )

        return RoomAnalysisResult(
            summary: summary,
            ceilingContour: contour,
            note: "Контур потолка извлечен из \(meshAnchors.count) ARMeshAnchor. В editor уже доступен 2D top-down polygon для дальнейшей разметки."
        )
    }

    private func sampleWorldPoints(from anchors: [ARMeshAnchor]) -> [SIMD3<Float>] {
        var points: [SIMD3<Float>] = []
        points.reserveCapacity(anchors.count * 240)

        for anchor in anchors {
            let vertexCount = anchor.geometry.vertices.count
            let stride = max(1, vertexCount / 220)

            var index = 0
            while index < vertexCount {
                let localVertex = anchor.geometry.vertex(at: index)
                let worldVertex = anchor.transform * SIMD4<Float>(
                    localVertex.x,
                    localVertex.y,
                    localVertex.z,
                    1
                )
                points.append(SIMD3<Float>(worldVertex.x, worldVertex.y, worldVertex.z))
                index += stride
            }
        }

        return points
    }

    private func uniqueProjectedPoints(from points: [SIMD3<Float>]) -> [CeilingContourPoint] {
        var seen = Set<String>()
        var unique: [CeilingContourPoint] = []

        for point in points {
            let projected = CeilingContourPoint(x: Double(point.x), y: Double(point.z))
            let key = "\(Int((projected.x * 20).rounded())):\(Int((projected.y * 20).rounded()))"

            if seen.insert(key).inserted {
                unique.append(projected)
            }
        }

        return unique
    }

    private func convexHull(_ points: [CeilingContourPoint]) -> [CeilingContourPoint] {
        guard points.count > 3 else {
            return points
        }

        let sorted = points.sorted {
            if $0.x == $1.x {
                return $0.y < $1.y
            }
            return $0.x < $1.x
        }

        var lower: [CeilingContourPoint] = []
        for point in sorted {
            while lower.count >= 2 && cross(lower[lower.count - 2], lower[lower.count - 1], point) <= 0 {
                lower.removeLast()
            }
            lower.append(point)
        }

        var upper: [CeilingContourPoint] = []
        for point in sorted.reversed() {
            while upper.count >= 2 && cross(upper[upper.count - 2], upper[upper.count - 1], point) <= 0 {
                upper.removeLast()
            }
            upper.append(point)
        }

        lower.removeLast()
        upper.removeLast()
        return lower + upper
    }

    private func simplifyHull(_ points: [CeilingContourPoint]) -> [CeilingContourPoint] {
        guard points.count > 4 else {
            return points
        }

        var simplified: [CeilingContourPoint] = []

        for index in points.indices {
            let previous = points[(index - 1 + points.count) % points.count]
            let current = points[index]
            let next = points[(index + 1) % points.count]

            let turn = abs(cross(previous, current, next))
            let edgeLength = hypot(next.x - current.x, next.y - current.y)

            if turn > 0.02 || edgeLength > 0.18 {
                simplified.append(current)
            }
        }

        return simplified.count >= 4 ? simplified : points
    }

    private func centerContour(_ points: [CeilingContourPoint]) -> [CeilingContourPoint] {
        let centroidX = points.reduce(0) { $0 + $1.x } / Double(points.count)
        let centroidY = points.reduce(0) { $0 + $1.y } / Double(points.count)

        return points.map {
            CeilingContourPoint(
                x: $0.x - centroidX,
                y: $0.y - centroidY
            )
        }
    }

    private func percentile(in sortedValues: [Float], fraction: Float) -> Float {
        guard let first = sortedValues.first, let last = sortedValues.last else {
            return 0
        }

        if sortedValues.count == 1 {
            return first
        }

        let clamped = min(max(fraction, 0), 1)
        let index = Int(Float(sortedValues.count - 1) * clamped)
        return min(max(sortedValues[index], first), last)
    }

    private func cross(
        _ origin: CeilingContourPoint,
        _ a: CeilingContourPoint,
        _ b: CeilingContourPoint
    ) -> Double {
        (a.x - origin.x) * (b.y - origin.y) - (a.y - origin.y) * (b.x - origin.x)
    }
}

private extension ARMeshGeometry {
    func vertex(at index: Int) -> SIMD3<Float> {
        let vertices = self.vertices
        let pointer = vertices.buffer.contents().advanced(by: vertices.offset + (vertices.stride * index))
        let floatPointer = pointer.assumingMemoryBound(to: Float.self)
        return SIMD3<Float>(floatPointer[0], floatPointer[1], floatPointer[2])
    }
}
