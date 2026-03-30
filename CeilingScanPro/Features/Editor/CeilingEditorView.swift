import SwiftUI

struct CeilingEditorView: View {
    @StateObject private var store: EditorFeatureStore

    init(projectID: Project.ID, store: ProjectStore) {
        _store = StateObject(
            wrappedValue: EditorFeatureStore(
                projectID: projectID,
                projectStore: store
            )
        )
    }

    private var viewState: CeilingEditorViewState {
        store.viewState
    }

    var body: some View {
        Group {
            if let content = viewState.content {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        overviewCard(content.overview)
                        paletteCard(content.paletteItems)
                        editorCanvas(content)
                        inspectorCard(content.inspector)
                        saveCard(content.saveSection)
                        metricsCard(content.metrics)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
                .background(AppTheme.canvas.ignoresSafeArea())
                .navigationTitle(content.navigationTitle)
                .navigationBarTitleDisplayMode(.inline)
            } else {
                ContentUnavailableView(
                    viewState.unavailableTitle,
                    systemImage: viewState.unavailableSystemImage,
                    description: Text(viewState.unavailableDescription)
                )
            }
        }
        .task {
            store.send(.task)
        }
    }

    private func overviewCard(_ viewData: CeilingEditorOverviewViewData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewData.title)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(AppTheme.textPrimary)

            Text(viewData.summary)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            Text(viewData.contourSourceText)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(AppTheme.accentStrong)

            Text(viewData.savedLayoutText)
                .font(.footnote)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func paletteCard(_ items: [CeilingEditorPaletteItemViewData]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Палитра элементов")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            Text("Добавляй элементы в план и затем перетаскивай их по contour. Для line light и понижения уровня доступны отдельные параметры в inspector.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(items) { item in
                    Button {
                        store.send(.addFixtureTapped(item.type))
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: item.iconName)
                                .font(.headline)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.subheadline.weight(.semibold))
                                Text(item.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }

                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(toneColor(item.tone))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(toneColor(item.tone).opacity(0.12))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func editorCanvas(_ content: CeilingEditorContentViewData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("2D contour")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            GeometryReader { geometry in
                let layout = EditorLayout(contour: content.contour, size: geometry.size, inset: 28)

                ZStack {
                    GridBackground()
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                    Path { path in
                        layout.addContourPath(to: &path)
                    }
                    .fill(AppTheme.accent.opacity(0.18))

                    Path { path in
                        layout.addContourPath(to: &path)
                    }
                    .stroke(AppTheme.accentStrong, style: StrokeStyle(lineWidth: 3, lineJoin: .round))

                    ForEach(Array(content.contour.points.indices), id: \.self) { index in
                        let screenPoint = layout.modelToView(content.contour.points[index])
                        Text("\(index + 1)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Color.white)
                            .padding(6)
                            .background(
                                Circle()
                                    .fill(AppTheme.accentStrong)
                            )
                            .position(screenPoint)
                    }

                    ForEach(content.canvasFixtures) { fixture in
                        fixtureMarker(fixture, layout: layout)
                            .position(layout.modelToView(fixture.position))
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        let candidate = layout.viewToModel(value.location)
                                        store.send(.fixtureDragged(fixture.id, candidate))
                                    }
                            )
                            .onTapGesture {
                                store.send(.fixtureTapped(fixture.id))
                            }
                    }
                }
            }
            .frame(height: 380)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(AppTheme.outline, lineWidth: 1)
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func inspectorCard(_ viewData: CeilingEditorInspectorViewData) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Inspector")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            if let emptyStateText = viewData.emptyStateText {
                Text(emptyStateText)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(viewData.fixtureChips) { chip in
                            Button {
                                store.send(.fixtureTapped(chip.id))
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: chip.iconName)
                                        .font(.caption.weight(.semibold))
                                    Text(chip.title)
                                        .font(.caption.weight(.semibold))
                                }
                                .foregroundStyle(
                                    chip.isSelected
                                    ? Color.white
                                    : toneColor(chip.tone)
                                )
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(
                                            chip.isSelected
                                            ? toneColor(chip.tone)
                                            : toneColor(chip.tone).opacity(0.12)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if let selectedFixture = viewData.selectedFixture {
                    VStack(alignment: .leading, spacing: 12) {
                        DetailMetric(title: "Тип", value: selectedFixture.typeTitle)
                        DetailMetric(title: "Позиция", value: selectedFixture.positionText)

                        Picker("Тип элемента", selection: selectedTypeBinding(selectedFixture)) {
                            ForEach(selectedFixture.typeOptions) { option in
                                Text(option.title).tag(option.type)
                            }
                        }
                        .pickerStyle(.segmented)

                        if let spanControl = selectedFixture.spanControl {
                            Stepper(
                                value: spanBinding(spanControl.value),
                                in: spanControl.range,
                                step: spanControl.step
                            ) {
                                Text(spanControl.label)
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                        }

                        if let rotationControl = selectedFixture.rotationControl {
                            Stepper(
                                value: rotationBinding(rotationControl.value),
                                in: rotationControl.range,
                                step: rotationControl.step
                            ) {
                                Text(rotationControl.label)
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                        }

                        if let dropHeightControl = selectedFixture.dropHeightControl {
                            Stepper(
                                value: dropHeightBinding(dropHeightControl.value),
                                in: dropHeightControl.range,
                                step: dropHeightControl.step
                            ) {
                                Text(dropHeightControl.label)
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                        }

                        DetailMetric(title: "Вклад в смету", value: selectedFixture.costText)

                        Button(role: .destructive) {
                            store.send(.deleteSelectedFixtureTapped)
                        } label: {
                            Label("Удалить элемент", systemImage: "trash")
                                .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func saveCard(_ viewData: CeilingEditorSaveViewData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewData.title)
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            Text(viewData.summary)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            Button {
                store.send(.saveTapped)
            } label: {
                HStack {
                    Label(viewData.buttonTitle, systemImage: "square.and.arrow.down.fill")
                        .font(.headline)

                    Spacer()

                    Text(viewData.elementCountText)
                        .font(.subheadline.weight(.semibold))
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

            if let savedPlanText = viewData.savedPlanText {
                Text(savedPlanText)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func metricsCard(_ metrics: [CeilingEditorMetricViewData]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Editor metrics")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            ForEach(metrics) { metric in
                DetailMetric(title: metric.title, value: metric.value)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private func selectedTypeBinding(_ viewData: CeilingEditorSelectedFixtureViewData) -> Binding<CeilingFixtureType> {
        Binding(
            get: { viewData.type },
            set: { newValue in
                store.send(.selectedFixtureTypeChanged(newValue))
            }
        )
    }

    private func spanBinding(_ value: Double) -> Binding<Double> {
        Binding(
            get: { value },
            set: { newValue in
                store.send(.selectedFixtureSpanChanged(newValue))
            }
        )
    }

    private func rotationBinding(_ value: Double) -> Binding<Double> {
        Binding(
            get: { value },
            set: { newValue in
                store.send(.selectedFixtureRotationChanged(newValue))
            }
        )
    }

    private func dropHeightBinding(_ value: Double) -> Binding<Double> {
        Binding(
            get: { value },
            set: { newValue in
                store.send(.selectedFixtureDropHeightChanged(newValue))
            }
        )
    }

    private func toneColor(_ tone: ProjectBadgeTone) -> Color {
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

    @ViewBuilder
    private func fixtureMarker(_ fixture: CeilingEditorCanvasFixtureViewData, layout: EditorLayout) -> some View {
        let tint = toneColor(fixture.tone)

        switch fixture.type {
        case .light:
            Circle()
                .fill(tint)
                .frame(width: 18, height: 18)
                .overlay(Circle().stroke(Color.white, lineWidth: 2))
                .overlay(selectionRing(isSelected: fixture.isSelected, tint: tint, size: 26))

        case .vent:
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(tint)
                .frame(width: 22, height: 22)
                .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).stroke(Color.white, lineWidth: 2))
                .overlay(selectionRing(isSelected: fixture.isSelected, tint: tint, size: 30))

        case .lineLight:
            Capsule(style: .continuous)
                .fill(tint)
                .frame(width: max(34, layout.modelLengthToView(fixture.span)), height: 12)
                .rotationEffect(.degrees(fixture.rotationDegrees))
                .overlay(
                    selectionRing(
                        isSelected: fixture.isSelected,
                        tint: tint,
                        size: max(42, layout.modelLengthToView(fixture.span) + 10)
                    )
                )

        case .levelDrop:
            ZStack {
                Circle()
                    .fill(tint.opacity(0.16))
                Circle()
                    .stroke(tint, lineWidth: 3)
                Text("\(Int(round(fixture.dropHeight * 100)))")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(tint)
            }
            .frame(
                width: max(34, layout.modelLengthToView(fixture.span)),
                height: max(34, layout.modelLengthToView(fixture.span))
            )
            .overlay(
                selectionRing(
                    isSelected: fixture.isSelected,
                    tint: tint,
                    size: max(42, layout.modelLengthToView(fixture.span) + 10)
                )
            )
        }
    }

    @ViewBuilder
    private func selectionRing(isSelected: Bool, tint: Color, size: CGFloat) -> some View {
        if isSelected {
            Circle()
                .stroke(tint.opacity(0.35), lineWidth: 6)
                .frame(width: size, height: size)
        }
    }
}

private struct EditorLayout {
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

    func modelLengthToView(_ value: Double) -> CGFloat {
        CGFloat(value) * scale
    }

    func viewToModel(_ point: CGPoint) -> CeilingContourPoint {
        CeilingContourPoint(
            x: bounds.minX + Double((point.x - origin.x) / scale),
            y: bounds.maxY - Double((point.y - origin.y) / scale)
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
}

private struct GridBackground: View {
    var body: some View {
        GeometryReader { geometry in
            let step: CGFloat = 28
            Path { path in
                stride(from: 0, through: geometry.size.width, by: step).forEach { x in
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: geometry.size.height))
                }

                stride(from: 0, through: geometry.size.height, by: step).forEach { y in
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: geometry.size.width, y: y))
                }
            }
            .stroke(AppTheme.outline, lineWidth: 1)
            .background(Color.white.opacity(0.72))
        }
    }
}

private struct DetailMetric: View {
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
