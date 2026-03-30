import SwiftUI

struct ProjectRowView: View {
    let model: ProjectRowViewData
    let isHighlighted: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(2)

                    Text(model.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 6) {
                    StatusBadge(model: model.stageBadge)
                    StatusBadge(model: model.syncBadge)
                }
            }

            Text(model.note)
                .font(.footnote)
                .foregroundStyle(AppTheme.textSecondary)
                .lineLimit(2)

            spatialPreview

            metricsStrip

            HStack(alignment: .center, spacing: 12) {
                StatusBadge(model: model.readinessBadge, size: .small)

                Spacer(minLength: 12)

                Text(model.updatedAtText)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(16)
        .background(cardBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(isHighlighted ? AppTheme.accent : AppTheme.outline, lineWidth: isHighlighted ? 2 : 1)
        )
        .shadow(
            color: isHighlighted ? AppTheme.accent.opacity(0.18) : Color.black.opacity(0.06),
            radius: isHighlighted ? 22 : 16,
            x: 0,
            y: isHighlighted ? 12 : 10
        )
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(isHighlighted ? AppTheme.cardBackgroundHighlighted : AppTheme.cardBackground)
    }

    private var spatialPreview: some View {
        HStack(alignment: .top, spacing: 10) {
            previewPanel(
                title: "Contour",
                caption: model.previewSourceText
            ) {
                ProjectContourPreview(
                    contour: model.contour,
                    fixtures: model.fixtures
                )
            }

            previewPanel(
                title: "3D",
                caption: model.heightText
            ) {
                ProjectPseudo3DPreview(
                    contour: model.contour,
                    fixtures: model.fixtures
                )
            }
        }
    }

    private var metricsStrip: some View {
        HStack(spacing: 0) {
            ForEach(Array(model.metrics.enumerated()), id: \.offset) { index, metric in
                metricColumn(metric)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if index < model.metrics.count - 1 {
                    Divider()
                        .frame(height: 34)
                        .overlay(AppTheme.outline)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.surfaceMuted)
        )
    }

    private func metricColumn(_ metric: ProjectMetricViewData) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(metric.title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            Text(metric.value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 8)
    }

    private func previewPanel<Content: View>(
        title: String,
        caption: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer(minLength: 8)

                Text(caption)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            content()
                .frame(maxWidth: .infinity)
                .frame(height: 76)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.surfaceMuted)
        )
    }
}

private struct StatusBadge: View {
    enum Size {
        case regular
        case small
    }

    let model: ProjectBadgeViewData
    var size: Size = .regular

    var body: some View {
        Text(model.title)
            .font(size == .regular ? .caption.weight(.semibold) : .caption2.weight(.semibold))
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, size == .regular ? 10 : 9)
            .padding(.vertical, size == .regular ? 6 : 5)
            .background(
                Capsule(style: .continuous)
                    .fill(backgroundColor)
            )
    }

    private var foregroundColor: Color {
        switch model.tone {
        case .accent:
            return AppTheme.accentStrong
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

    private var backgroundColor: Color {
        switch model.tone {
        case .accent:
            return AppTheme.accent.opacity(0.14)
        case .success:
            return AppTheme.success.opacity(0.14)
        case .warning:
            return AppTheme.warning.opacity(0.14)
        case .danger:
            return AppTheme.danger.opacity(0.14)
        case .neutral:
            return AppTheme.outline.opacity(0.9)
        }
    }
}

private struct ProjectContourPreview: View {
    let contour: CeilingContour?
    let fixtures: [CeilingFixture]

    var body: some View {
        GeometryReader { geometry in
            if let contour {
                let layout = ProjectPreviewLayout(
                    contour: contour,
                    size: geometry.size,
                    inset: 12
                )

                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white.opacity(0.62))

                    Path { path in
                        layout.addContourPath(to: &path)
                    }
                    .fill(AppTheme.accent.opacity(0.16))

                    Path { path in
                        layout.addContourPath(to: &path)
                    }
                    .stroke(AppTheme.accentStrong, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))

                    ForEach(Array(fixtures.prefix(8))) { fixture in
                        previewFixtureMarker(type: fixture.type)
                            .position(layout.modelToView(fixture.position))
                    }
                }
            } else {
                previewPlaceholder(
                    icon: "sensor.tag.radiowaves.forward",
                    title: "Нет contour",
                    caption: "Сначала сохрани scan"
                )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct ProjectPseudo3DPreview: View {
    let contour: CeilingContour?
    let fixtures: [CeilingFixture]

    var body: some View {
        GeometryReader { geometry in
            if let contour {
                let layout = ProjectPreviewLayout(
                    contour: contour,
                    size: geometry.size,
                    inset: 12
                )
                let projectedHeight = min(max(CGFloat(contour.ceilingHeight) * 8, 10), 20)
                let projection = CGSize(width: projectedHeight * 0.65, height: -projectedHeight)

                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(0.74), AppTheme.accent.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    ForEach(Array(contour.points.indices), id: \.self) { index in
                        let current = layout.modelToView(contour.points[index])
                        let next = layout.modelToView(contour.points[(index + 1) % contour.points.count])
                        let topCurrent = current.offsetBy(projection)
                        let topNext = next.offsetBy(projection)

                        Path { path in
                            path.move(to: current)
                            path.addLine(to: next)
                            path.addLine(to: topNext)
                            path.addLine(to: topCurrent)
                            path.closeSubpath()
                        }
                        .fill(AppTheme.accent.opacity(0.08))
                    }

                    Path { path in
                        layout.addProjectedContourPath(to: &path, projection: projection)
                    }
                    .fill(AppTheme.accent.opacity(0.16))

                    Path { path in
                        layout.addProjectedContourPath(to: &path, projection: projection)
                    }
                    .stroke(AppTheme.accentStrong, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))

                    ForEach(Array(contour.points.indices), id: \.self) { index in
                        let bottomPoint = layout.modelToView(contour.points[index])
                        let topPoint = bottomPoint.offsetBy(projection)

                        Path { path in
                            path.move(to: bottomPoint)
                            path.addLine(to: topPoint)
                        }
                        .stroke(AppTheme.accentStrong.opacity(0.45), lineWidth: 1.5)
                    }

                    ForEach(Array(fixtures.prefix(6))) { fixture in
                        previewFixtureMarker(type: fixture.type)
                            .scaleEffect(0.82)
                            .position(layout.modelToView(fixture.position).offsetBy(projection))
                    }
                }
            } else {
                previewPlaceholder(
                    icon: "cube.fill",
                    title: "3D preview",
                    caption: "Появится после scan"
                )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct ProjectPreviewLayout {
    let contour: CeilingContour
    let size: CGSize
    let inset: CGFloat

    private var bounds: ContourBounds {
        contour.bounds
    }

    private var scale: CGFloat {
        let availableWidth = max(size.width - inset * 2, 1)
        let availableHeight = max(size.height - inset * 2, 1)
        let widthScale = availableWidth / CGFloat(bounds.width)
        let heightScale = availableHeight / CGFloat(bounds.height)
        return min(widthScale, heightScale)
    }

    private var origin: CGPoint {
        CGPoint(
            x: inset + (size.width - inset * 2 - CGFloat(bounds.width) * scale) / 2,
            y: inset + (size.height - inset * 2 - CGFloat(bounds.height) * scale) / 2
        )
    }

    func modelToView(_ point: CeilingContourPoint) -> CGPoint {
        CGPoint(
            x: origin.x + CGFloat(point.x - bounds.minX) * scale,
            y: origin.y + CGFloat(bounds.maxY - point.y) * scale
        )
    }

    func addContourPath(to path: inout Path) {
        guard let first = contour.points.first else {
            return
        }

        path.move(to: modelToView(first))
        contour.points.dropFirst().forEach {
            path.addLine(to: modelToView($0))
        }
        path.closeSubpath()
    }

    func addProjectedContourPath(to path: inout Path, projection: CGSize) {
        guard let first = contour.points.first else {
            return
        }

        path.move(to: modelToView(first).offsetBy(projection))
        contour.points.dropFirst().forEach {
            path.addLine(to: modelToView($0).offsetBy(projection))
        }
        path.closeSubpath()
    }
}

@ViewBuilder
private func previewFixtureMarker(type: CeilingFixtureType) -> some View {
    switch type {
    case .light:
        Circle()
            .fill(AppTheme.warning)
            .frame(width: 10, height: 10)
            .overlay(Circle().stroke(Color.white, lineWidth: 1.5))

    case .vent:
        RoundedRectangle(cornerRadius: 3, style: .continuous)
            .fill(AppTheme.accent)
            .frame(width: 12, height: 12)
            .overlay(RoundedRectangle(cornerRadius: 3, style: .continuous).stroke(Color.white, lineWidth: 1.5))

    case .lineLight:
        Capsule(style: .continuous)
            .fill(AppTheme.success)
            .frame(width: 18, height: 8)
            .overlay(Capsule(style: .continuous).stroke(Color.white, lineWidth: 1.2))

    case .levelDrop:
        Circle()
            .fill(AppTheme.danger.opacity(0.18))
            .overlay(Circle().stroke(AppTheme.danger, lineWidth: 2))
            .frame(width: 14, height: 14)
    }
}

private func previewPlaceholder(
    icon: String,
    title: String,
    caption: String
) -> some View {
    VStack(spacing: 8) {
        Image(systemName: icon)
            .font(.system(size: 22, weight: .semibold))
            .foregroundStyle(AppTheme.textSecondary)

        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(AppTheme.textPrimary)

        Text(caption)
            .font(.caption2)
            .foregroundStyle(AppTheme.textSecondary)
            .multilineTextAlignment(.center)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.white.opacity(0.62))
    )
}

private extension CGPoint {
    func offsetBy(_ size: CGSize) -> CGPoint {
        CGPoint(x: x + size.width, y: y + size.height)
    }
}
