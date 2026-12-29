import SwiftUI
import UIKit

/// Étape 3 de XOS : Écran d'accueil (Style 1 : verre fumé asymétrique)
/// - Barre de statut XOS masquée
/// - Mode modification persistant (s.isHomeEditing) : ne se ferme qu'avec le bouton OK
/// - Appui long 1,5 s : déclenchement automatique PENDANT que le doigt est encore appuyé
/// - Pas de contour bleu autour des icônes en mode édition
/// - Glisser-déposer avec changement de page en maintenant sur le bord + réinitialisation propre anti-gel
/// - Pages vides de fin supprimées uniquement en quittant le mode édition avec OK
struct HomeView: View {
    @EnvironmentObject var s: XOSState

    @State private var wigglePhase = false
    @State private var currentPage = 0
    @State private var extraPages = 0

    // Appui long auto-déclenché à 1,5 s (sans attendre le relâchement)
    @State private var holdEditWork: DispatchWorkItem? = nil
    @State private var holdStartPoint: CGPoint? = nil

    // État du glisser-déposer
    @State private var draggingSlot: Int? = nil
    @State private var dragLocation: CGPoint = .zero
    @State private var dragStartCenter: CGPoint = .zero
    @State private var hoveredSlot: Int? = nil
    @State private var edgePageWork: DispatchWorkItem? = nil
    @State private var edgePageDirection: Int = 0

    // Sauvegarde / chargement d'écrans d'accueil
    @State private var showLayoutsSheet = false
    @State private var selectedDockEditIndex: Int? = nil
    @State private var showDockPicker = false
    @State private var newLayoutName = ""
    @State private var pendingUninstallApp: XOSAppItem? = nil

    private func appLookup() -> [String: XOSAppItem] {
        Dictionary(uniqueKeysWithValues: s.allAvailableApps.map { ($0.id, $0) })
    }

    var body: some View {
        GeometryReader { geo in
            let cols = max(2, min(s.gridColumns, 6))
            let rows = max(2, min(s.gridRows, 7))
            let effectiveRows = rows
            let slotsPerPage = max(1, cols * effectiveRows)
            let usedPages = max(1, Int(ceil(Double(max(1, s.homeSlots.count)) / Double(slotsPerPage))))
            let maxExtra = 1
            let clampedExtra = min(extraPages, maxExtra)
            let pageCount = max(usedPages, usedPages + clampedExtra)
            let safePage = max(0, min(currentPage, pageCount - 1))

            let spacing: CGFloat = cols >= 5 ? 10 : (cols == 4 ? 20 : 14)
            let horizontalPadding: CGFloat = cols == 4 ? 24 : 20
            let rowSpacing: CGFloat = cols == 4 ? 22 : 18
            let usableWidth = max(120, geo.size.width - horizontalPadding * 2 - spacing * CGFloat(cols - 1))
            let tileSize = min(cols == 4 ? 64 : 84, floor(usableWidth / CGFloat(cols)))
            let cellHeight: CGFloat = tileSize + (s.showAppLabels ? 22 : 6)

            VStack(spacing: 0) {
                if s.isHomeEditing {
                    editToolbar(pageCount: pageCount, slotsPerPage: slotsPerPage)
                        .padding(.horizontal, horizontalPadding)
                        .padding(.top, 14)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))

                } else {
                    Spacer().frame(height: 54)
                }

                // Zone de pages
                if s.isHomeEditing {
                    editGridPage(
                        pageIndex: safePage,
                        pageCount: pageCount,
                        cols: cols,
                        rows: effectiveRows,
                        slotsPerPage: slotsPerPage,
                        spacing: spacing,
                        rowSpacing: rowSpacing,
                        tileSize: tileSize,
                        cellHeight: cellHeight,
                        horizontalPadding: horizontalPadding
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                } else {
                    TabView(selection: $currentPage) {
                        XOSSearchView()
                            .tag(-1)

                        ForEach(0..<pageCount, id: \.self) { pageIndex in
                            normalGridPage(
                                pageIndex: pageIndex,
                                cols: cols,
                                slotsPerPage: slotsPerPage,
                                spacing: spacing,
                                rowSpacing: rowSpacing,
                                tileSize: tileSize,
                                cellHeight: cellHeight,
                                horizontalPadding: horizontalPadding
                            )
                            .tag(pageIndex)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: pageCount > 1 ? .always : .never))
                    // Points blancs semi-transparents comme iOS (au lieu de la couleur d'accent par défaut de SwiftUI)
                    .onAppear {
                        UIPageControl.appearance().currentPageIndicatorTintColor = .white
                        UIPageControl.appearance().pageIndicatorTintColor = UIColor.white.withAlphaComponent(0.35)
                    }
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                guard !s.isHomeEditing && currentPage >= 0 else { return }
                                if holdStartPoint == nil {
                                    holdStartPoint = value.startLocation
                                    scheduleEditHold()
                                } else {
                                    let dist = hypot(value.translation.width, value.translation.height)
                                    if dist > 14 {
                                        cancelEditHold()
                                    }
                                }
                            }
                            .onEnded { _ in
                                cancelEditHold()
                            }
                    )
                }

                // Dock et points de page gardent une opacité fluide sans redimensionner le TabView pendant le glissement
                VStack(spacing: 0) {
                    if pageCount > 1 {
                        HStack(spacing: 7) {
                            ForEach(0..<pageCount, id: \.self) { idx in
                                Circle()
                                    .fill(idx == safePage
                                          ? (s.isDark ? Color.white : Color.black.opacity(0.82))
                                          : (s.isDark ? Color.white.opacity(0.35) : Color.black.opacity(0.24)))
                                    .frame(width: 7, height: 7)
                                    .onTapGesture {
                                        withAnimation(XOSMotion.shared.micro) {
                                            currentPage = idx
                                        }
                                    }
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 8)
                    } else {
                        Spacer().frame(height: 12)
                    }

                    homeDock(tileSize: min(60, tileSize))
                        .padding(.horizontal, horizontalPadding)
                        .padding(.bottom, 12)
                }
                .opacity((currentPage >= 0 || s.isHomeEditing) ? 1.0 : 0.0)
                .allowsHitTesting(currentPage >= 0 || s.isHomeEditing)
                .animation(XOSMotion.shared.micro, value: currentPage)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onChange(of: pageCount) { newCount in
                if currentPage >= newCount {
                    currentPage = max(0, newCount - 1)
                }
            }
        }
        .animation(.snappy(duration: 0.34), value: s.isHomeEditing)
        .onAppear {
            if s.isHomeEditing {
                startWiggle()
            }
        }
        .onDisappear {
            cancelEditHold()
            resetDragState()
        }
        .onChange(of: s.isHomeEditing) { editing in
            if editing {
                startWiggle()
            } else {
                wigglePhase = false
                resetDragState()
                extraPages = 0
            }
        }
        .xosModal(isPresented: $showLayoutsSheet, title: s.t("Écrans d’accueil", "Saved Home layouts")) {
            layoutsSheet
        }
        .xosModal(isPresented: $showDockPicker, title: s.t("App du dock", "Dock app")) {
            dockAppPickerSheet
        }
        .xosModal(
            isPresented: Binding(get: { s.openFolderID != nil }, set: { if !$0 { s.openFolderID = nil } }),
            title: s.openFolderID.flatMap { s.folders[$0]?.name } ?? s.t("Dossier", "Folder")
        ) {
            folderSheet
        }
        .alert(
            s.t("Désinstaller l’app ?", "Uninstall app?"),
            isPresented: Binding(
                get: { pendingUninstallApp != nil },
                set: { if !$0 { pendingUninstallApp = nil } }
            ),
            presenting: pendingUninstallApp
        ) { app in
            Button(s.t("Désinstaller", "Uninstall"), role: .destructive) {
                withAnimation(.snappy(duration: 0.3)) {
                    s.uninstallStoreApps([app.id])
                }
                pendingUninstallApp = nil
            }
            Button(s.t("Annuler", "Cancel"), role: .cancel) {
                pendingUninstallApp = nil
            }
        } message: { app in
            Text(s.t("« \(s.appName(app)) » sera retirée de l’écran d’accueil. Tu pourras la réinstaller dans X Store.", "\"\(s.appName(app))\" will be removed from your Home screen. You can reinstall it in X Store."))
        }
    }

    // MARK: - Appui long automatique 1,5 s (sans attendre le relâchement)
    private func scheduleEditHold() {
        cancelEditHold()
        let work = DispatchWorkItem {
            guard !s.isHomeEditing else { return }
            holdStartPoint = nil
            holdEditWork = nil
            enterEditMode()
        }
        holdEditWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    private func cancelEditHold() {
        holdEditWork?.cancel()
        holdEditWork = nil
        holdStartPoint = nil
    }

    // MARK: - Écriture différée et déduplicée de la position d'icône (évite la boucle de re-rendu infinie)
    private func updateIconFrameIfNeeded(key: String, appID: String?, rect: CGRect) {
        let needsKey = s.iconFrames[key] != rect
        let needsApp = appID != nil && s.iconFrames[appID!] != rect
        guard needsKey || needsApp else { return }
        DispatchQueue.main.async {
            if s.iconFrames[key] != rect { s.iconFrames[key] = rect }
            if let appID, s.iconFrames[appID] != rect { s.iconFrames[appID] = rect }
        }
    }

    private func resetDragState() {
        edgePageWork?.cancel()
        edgePageWork = nil
        edgePageDirection = 0
        draggingSlot = nil
        hoveredSlot = nil
        dragLocation = .zero
    }

    // MARK: - Mode navigation normal
    private func normalGridPage(
        pageIndex: Int,
        cols: Int,
        slotsPerPage: Int,
        spacing: CGFloat,
        rowSpacing: CGFloat,
        tileSize: CGFloat,
        cellHeight: CGFloat,
        horizontalPadding: CGFloat
    ) -> some View {
        let lookup = appLookup()
        let gridItems = Array(repeating: GridItem(.flexible(), spacing: spacing), count: cols)
        let startSlot = pageIndex * slotsPerPage

        return VStack(spacing: 0) {
            Spacer().frame(height: 16)
            LazyVGrid(columns: gridItems, spacing: rowSpacing) {
                ForEach(0..<slotsPerPage, id: \.self) { localIdx in
                    let globalSlot = startSlot + localIdx
                    let appID = globalSlot < s.homeSlots.count ? s.homeSlots[globalSlot] : nil

                    if let id = appID, let folder = s.folders[id] {
                        Button {
                            XOSHaptics.light()
                            s.openFolderID = id
                        } label: {
                            XOSFolderTile(folder: folder, lookup: lookup, size: tileSize, isDark: s.isDark, accent: s.accentColor, showLabel: s.showAppLabels)
                        }
                        .buttonStyle(.plain)
                        .frame(height: cellHeight, alignment: .top)
                    } else if let id = appID, let app = lookup[id] {
                        let installProg = s.installingProgress[app.id]
                        Button {
                            cancelEditHold()
                            guard installProg == nil else { return }
                            XOSHaptics.light()
                            if let exactRect = s.iconFrames["grid:\(globalSlot)"] {
                                s.lastTappedIconFrames[app.id] = exactRect
                            }
                            withAnimation(.smooth(duration: 0.30)) {
                                s.openApp(app.id)
                            }
                        } label: {
                            ZStack(alignment: .top) {
                                XOSAppIconTile(
                                    app: app,
                                    label: s.appName(app),
                                    size: tileSize,
                                    shape: s.iconShape,
                                    style: s.iconStyle,
                                    accent: s.accentColor,
                                    showLabel: s.showAppLabels,
                                    badgeCount: installProg == nil ? s.badgeCount(for: app.id) : 0
                                )
                                .opacity(installProg == nil ? 1.0 : 0.72)

                                if let p = installProg {
                                    XOSInstallGridView(
                                        progress: p,
                                        accent: s.accentColor,
                                        cornerRadius: s.iconShape.radius(for: tileSize),
                                        gridSize: 6,
                                        showPercentage: true,
                                        fontSize: 12
                                    )
                                    .frame(width: tileSize, height: tileSize)
                                }
                            }
                            .frame(height: cellHeight, alignment: .top)
                            .background(
                                GeometryReader { ig in
                                    // Arrondi au point entier : élimine le bruit sous-pixel qui,
                                    // combiné à l'écriture directe dans un @Published partagé,
                                    // déclenche une boucle de re-rendu infinie (crash watchdog).
                                    let f = ig.frame(in: .named("XOSRootSpace"))
                                    let exact = CGRect(
                                        x: (f.minX + max(0, (f.width - tileSize) / 2)).rounded(),
                                        y: f.minY.rounded(),
                                        width: tileSize.rounded(),
                                        height: tileSize.rounded()
                                    )
                                    Color.clear
                                        .onAppear {
                                            updateIconFrameIfNeeded(key: "grid:\(globalSlot)", appID: app.id, rect: exact)
                                        }
                                        .onChange(of: exact) { rect in
                                            updateIconFrameIfNeeded(key: "grid:\(globalSlot)", appID: app.id, rect: rect)
                                        }
                                }
                            )
                        }
                        .buttonStyle(XOSIconPressButtonStyle())
                    } else {
                        Color.clear
                            .frame(width: tileSize, height: cellHeight)
                            .contentShape(Rectangle())
                    }
                }
            }
            .padding(.horizontal, horizontalPadding)
            Spacer(minLength: 24)
        }
    }

    // MARK: - Mode modification (glisser-déposer sans contour bleu + bord change de page)
    private func editGridPage(
        pageIndex: Int,
        pageCount: Int,
        cols: Int,
        rows: Int,
        slotsPerPage: Int,
        spacing: CGFloat,
        rowSpacing: CGFloat,
        tileSize: CGFloat,
        cellHeight: CGFloat,
        horizontalPadding: CGFloat
    ) -> some View {
        let lookup = appLookup()
        let startSlot = pageIndex * slotsPerPage

        return GeometryReader { gridGeo in
            let gridWidth = max(120, gridGeo.size.width - horizontalPadding * 2)
            let colWidth = (gridWidth - spacing * CGFloat(cols - 1)) / CGFloat(cols)
            let stepX = colWidth + spacing
            let stepY = cellHeight + rowSpacing

            func centerFor(localIndex: Int) -> CGPoint {
                let r = localIndex / cols
                let c = localIndex % cols
                return CGPoint(
                    x: horizontalPadding + CGFloat(c) * stepX + colWidth / 2,
                    y: CGFloat(r) * stepY + cellHeight / 2
                )
            }

            func localIndexFor(point: CGPoint) -> Int? {
                let relX = point.x - horizontalPadding
                let relY = point.y
                guard relX >= -18 && relX <= gridWidth + 18 && relY >= -18 else { return nil }
                let c = max(0, min(cols - 1, Int((relX / stepX).rounded(.towardZero))))
                let r = max(0, min(rows - 1, Int((relY / stepY).rounded(.towardZero))))
                let idx = r * cols + c
                return idx < slotsPerPage ? idx : nil
            }

            func checkEdgeSwitch(x: CGFloat) {
                let edgeThreshold: CGFloat = 28
                let desiredDir: Int
                if x < edgeThreshold && currentPage > 0 {
                    desiredDir = -1
                } else if x > gridGeo.size.width - edgeThreshold {
                    desiredDir = 1
                } else {
                    desiredDir = 0
                }

                if desiredDir == 0 {
                    edgePageWork?.cancel()
                    edgePageWork = nil
                    edgePageDirection = 0
                    return
                }
                if desiredDir == edgePageDirection && edgePageWork != nil { return }
                edgePageWork?.cancel()
                edgePageDirection = desiredDir
                let work = DispatchWorkItem {
                    guard draggingSlot != nil else { return }
                    withAnimation(.snappy(duration: 0.3)) {
                        if desiredDir < 0 && currentPage > 0 {
                            currentPage -= 1
                        } else if desiredDir > 0 {
                            if currentPage + 1 >= pageCount && extraPages < 1 {
                                extraPages = 1
                            }
                            if currentPage + 1 < max(pageCount, currentPage + 2) {
                                currentPage += 1
                            }
                        }
                    }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    edgePageWork = nil
                    edgePageDirection = 0
                }
                edgePageWork = work
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.55, execute: work)
            }

            return ZStack(alignment: .topLeading) {
                // Appui sur un fond vide : sort du mode édition (les icônes restent prioritaires)
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.snappy(duration: 0.3)) {
                            resetDragState()
                            extraPages = 0
                            s.trimTrailingEmptyHomePages(slotsPerPage: slotsPerPage)
                            s.isHomeEditing = false
                        }
                    }
                ForEach(0..<slotsPerPage, id: \.self) { localIdx in
                    let globalSlot = startSlot + localIdx
                    let appID = globalSlot < s.homeSlots.count ? s.homeSlots[globalSlot] : nil
                    let pt = centerFor(localIndex: localIdx)
                    let isTarget = hoveredSlot == globalSlot && draggingSlot != globalSlot
                    let isDraggingThis = draggingSlot == globalSlot

                    ZStack {
                        // Case libre en pointillés (cible discrète uniquement pendant le glisser)
                        XOSAsymmetricShape(corner: s.iconShape == .square ? 8 : 18, sharp: 4)
                            .stroke(
                                isTarget ? Color.white.opacity(0.65) : Color.primary.opacity(appID == nil ? 0.14 : 0.0),
                                style: StrokeStyle(lineWidth: isTarget ? 1.8 : 1.0, dash: isTarget ? [] : [4, 4])
                            )
                            .background(
                                XOSAsymmetricShape(corner: s.iconShape == .square ? 8 : 18, sharp: 4)
                                    .fill(isTarget ? Color.white.opacity(0.1) : Color.clear)
                            )
                            .frame(width: tileSize + 8, height: tileSize + 8)
                            .offset(y: s.showAppLabels ? -8 : 0)

                        if let id = appID, let folder = s.folders[id], !isDraggingThis {
                            XOSFolderTile(folder: folder, lookup: lookup, size: tileSize, isDark: s.isDark, accent: s.accentColor, showLabel: s.showAppLabels)
                                .frame(height: cellHeight, alignment: .top)
                                .contentShape(Rectangle())
                        }
                        if let id = appID, let app = lookup[id] {
                            // AUCUN contour bleu autour des icônes en mode édition
                            ZStack(alignment: .topLeading) {
                                XOSAppIconTile(
                                    app: app,
                                    label: s.appName(app),
                                    size: tileSize,
                                    shape: s.iconShape,
                                    style: s.iconStyle,
                                    accent: s.accentColor,
                                    showLabel: s.showAppLabels,
                                    badgeCount: s.badgeCount(for: app.id)
                                )
                                if s.isStoreApp(app.id) {
                                    Button {
                                        XOSHaptics.light()
                                        pendingUninstallApp = app
                                    } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .font(.system(size: 19))
                                            .foregroundStyle(.white, .red)
                                    }
                                    .buttonStyle(.plain)
                                    .offset(x: 4, y: -6)
                                }
                            }
                            .rotationEffect(.degrees(wigglePhase ? (localIdx % 2 == 0 ? 1.8 : -1.8) : (localIdx % 2 == 0 ? -1.8 : 1.8)))
                            .opacity(isDraggingThis ? 0.0 : 1.0)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 2, coordinateSpace: .named("XOSHomeEditGrid"))
                                    .onChanged { value in
                                        if draggingSlot == nil {
                                            draggingSlot = globalSlot
                                            dragStartCenter = pt
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                        }
                                        dragLocation = value.location
                                        checkEdgeSwitch(x: value.location.x)
                                        if let targetLocal = localIndexFor(point: value.location) {
                                            hoveredSlot = startSlot + targetLocal
                                        } else {
                                            hoveredSlot = nil
                                        }
                                    }
                                    .onEnded { value in
                                        let fromSlot = draggingSlot
                                        let targetLocal = localIndexFor(point: value.location)
                                        resetDragState()
                                        if let from = fromSlot, let tLocal = targetLocal {
                                            let to = currentPage * slotsPerPage + tLocal
                                            if to != from {
                                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                                let targetCenter = centerFor(localIndex: tLocal)
                                                let dx = value.location.x - targetCenter.x
                                                let dy = value.location.y - targetCenter.y
                                                let dist = (dx * dx + dy * dy).squareRoot()
                                                let targetOccupied = to < s.homeSlots.count && s.homeSlots[to] != nil
                                                withAnimation(.snappy(duration: 0.32)) {
                                                    if targetOccupied && dist < tileSize * 0.38 {
                                                        s.mergeHomeSlots(from: from, into: to)
                                                    } else {
                                                        s.moveHomeApp(fromSlot: from, toSlot: to)
                                                    }
                                                }
                                            }
                                        }
                                    }
                            )
                        }
                    }
                    .frame(width: colWidth, height: cellHeight)
                    .position(x: pt.x, y: pt.y)
                }

                // Icône flottante suivie sous le doigt
                if let dragging = draggingSlot,
                   dragging < s.homeSlots.count,
                   let id = s.homeSlots[dragging],
                   let app = lookup[id] {
                    XOSAppIconTile(
                        app: app,
                        label: s.appName(app),
                        size: tileSize,
                        shape: s.iconShape,
                        style: s.iconStyle,
                        accent: s.accentColor,
                        showLabel: s.showAppLabels,
                        badgeCount: s.badgeCount(for: app.id)
                    )
                    .scaleEffect(1.12)
                    .shadow(color: Color.black.opacity(0.14), radius: 8, y: 3)
                    .position(dragLocation == .zero ? dragStartCenter : dragLocation)
                    .allowsHitTesting(false)
                    .zIndex(100)
                }
            }
            .coordinateSpace(name: "XOSHomeEditGrid")
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .overlay(alignment: .bottom) {
            // Sélecteur de page pendant l'édition (+ 1 page libre maximum)
            HStack(spacing: 12) {
                Button {
                    if currentPage > 0 { currentPage -= 1 }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.caption.weight(.bold))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 10, sharp: 3))
                .disabled(currentPage == 0)
                .opacity(currentPage == 0 ? 0.35 : 1)

                Text("\(s.t("Page", "Page")) \(currentPage + 1) / \(pageCount)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()

                Button {
                    if currentPage + 1 < pageCount {
                        currentPage += 1
                    } else if extraPages < 1 {
                        extraPages = 1
                        currentPage += 1
                    }
                } label: {
                    Image(systemName: currentPage + 1 < pageCount ? "chevron.right" : "plus")
                        .font(.caption.weight(.bold))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 10, sharp: 3))
                .disabled(currentPage + 1 >= pageCount && extraPages >= 1)
                .opacity(currentPage + 1 >= pageCount && extraPages >= 1 ? 0.35 : 1)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 18, sharp: 4, glowIntensity: 0.75)
            .padding(.bottom, 54)
        }
    }

    // MARK: - Barre du mode modification
    private func editToolbar(pageCount: Int, slotsPerPage: Int) -> some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.snappy(duration: 0.3)) {
                    s.createEmptyFolder()
                }
            } label: {
                Label(s.t("Dossier", "Folder"), systemImage: "folder.badge.plus")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .frame(height: 34)
            }
            .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 11, sharp: 3))

            Button {
                withAnimation(.snappy(duration: 0.3)) {
                    s.undoHomeLayout()
                }
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.caption.weight(.bold))
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 11, sharp: 3))
            .disabled(!s.canUndoHomeLayout)
            .opacity(s.canUndoHomeLayout ? 1 : 0.35)

            Button {
                withAnimation(.snappy(duration: 0.3)) {
                    s.redoHomeLayout()
                }
            } label: {
                Image(systemName: "arrow.uturn.forward")
                    .font(.caption.weight(.bold))
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 11, sharp: 3))
            .disabled(!s.canRedoHomeLayout)
            .opacity(s.canRedoHomeLayout ? 1 : 0.35)

            Button {
                showLayoutsSheet = true
            } label: {
                Label(s.t("Dispositions", "Layouts"), systemImage: "bookmark.fill")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .frame(height: 34)
            }
            .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 11, sharp: 3))

            Spacer()

            Button {
                withAnimation(.snappy(duration: 0.3)) {
                    resetDragState()
                    extraPages = 0
                    s.trimTrailingEmptyHomePages(slotsPerPage: slotsPerPage)
                    s.isHomeEditing = false
                }
            } label: {
                Text(s.t("Terminer", "Done"))
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 16)
                    .frame(height: 34)
            }
            .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 12, sharp: 3))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 20, sharp: 4, glowIntensity: 0.9)
    }

    // MARK: - Feuille de sauvegarde / chargement d'écrans d'accueil
    private var layoutsSheet: some View {
        VStack(spacing: 14) {
                HStack(spacing: 10) {
                    XOSTextField(id: "home_layout_name", placeholder: s.t("Nom de la disposition…", "Layout name…"), text: $newLayoutName)
                        .padding(.horizontal, 14)
                        .frame(height: 44)
                        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 14, sharp: 4, glowIntensity: 0.65)

                    Button {
                        s.saveHomeLayout(name: newLayoutName)
                        newLayoutName = ""
                    } label: {
                        Text(s.t("Enregistrer", "Save"))
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 16)
                            .frame(height: 44)
                    }
                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 14, sharp: 4))
                    .disabled(newLayoutName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)

                if s.savedHomeLayouts.isEmpty {
                    Spacer()
                    VStack(spacing: 10) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 36, weight: .ultraLight))
                            .foregroundStyle(s.accentColor)
                        Text(s.t("Aucun écran d’accueil enregistré", "No saved Home layouts"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(s.savedHomeLayouts) { snap in
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(snap.name)
                                            .font(.subheadline.weight(.semibold))
                                        Text(layoutDateText(snap.savedAt))
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button {
                                        s.loadHomeLayout(snap)
                                        showLayoutsSheet = false
                                    } label: {
                                        Text(s.t("Charger", "Load"))
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 12)
                                            .frame(height: 32)
                                    }
                                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, isPrimary: true, corner: 10, sharp: 3))

                                    Button {
                                        s.deleteHomeLayout(snap.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundStyle(.red)
                                            .frame(width: 32, height: 32)
                                    }
                                    .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: .red, corner: 10, sharp: 3))
                                }
                                .padding(14)
                                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 20, sharp: 5, glowIntensity: 0.7)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 24)
                    }
                }
            }
        .frame(minHeight: 240)
    }


    // MARK: - Dock personnalisable en bas de l'Accueil (modifiable en mode édition)
    private func homeDock(tileSize: CGFloat) -> some View {
        let lookup = appLookup()
        let dockIDs = s.dockAppIDs
        return VStack(spacing: 6) {
            if s.isHomeEditing {
                Text(s.t("Touche une app du dock pour la changer ou glisse-la", "Tap a dock app to swap or drag to reorder"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            HStack(spacing: 16) {
                ForEach(dockIDs.indices, id: \.self) { idx in
                    let appID = dockIDs[idx]
                    if let app = lookup[appID] {
                        Button {
                            if s.isHomeEditing {
                                XOSHaptics.light()
                                selectedDockEditIndex = idx
                                showDockPicker = true
                            } else {
                                XOSHaptics.light()
                                if let dockRect = s.iconFrames["dock:\(idx)"] {
                                    s.lastTappedIconFrames[app.id] = dockRect
                                }
                                withAnimation(.smooth(duration: 0.30)) {
                                    s.openApp(app.id)
                                }
                            }
                        } label: {
                            ZStack(alignment: .topTrailing) {
                                XOSAppIconTile(
                                    app: app,
                                    label: s.appName(app),
                                    size: tileSize,
                                    shape: s.iconShape,
                                    style: s.iconStyle,
                                    accent: s.accentColor,
                                    showLabel: false,
                                    badgeCount: s.isHomeEditing ? 0 : s.badgeCount(for: app.id)
                                )
                                .rotationEffect(.degrees(s.isHomeEditing ? (wigglePhase ? (idx % 2 == 0 ? 1.5 : -1.5) : (idx % 2 == 0 ? -1.5 : 1.5)) : 0))
                                if s.isHomeEditing {
                                    Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(.white, s.accentColor)
                                        .offset(x: 4, y: -4)
                                }
                            }
                            .background(
                                GeometryReader { ig in
                                    let raw = ig.frame(in: .named("XOSRootSpace"))
                                    let f = CGRect(x: raw.minX.rounded(), y: raw.minY.rounded(), width: raw.width.rounded(), height: raw.height.rounded())
                                    Color.clear
                                        .onAppear {
                                            guard f.width > 10 else { return }
                                            updateIconFrameIfNeeded(key: "dock:\(idx)", appID: s.iconFrames[app.id] == nil ? app.id : nil, rect: f)
                                        }
                                        .onChange(of: f) { rect in
                                            guard rect.width > 10 else { return }
                                            updateIconFrameIfNeeded(key: "dock:\(idx)", appID: s.iconFrames[app.id] == nil ? app.id : nil, rect: rect)
                                        }
                                }
                            )
                        }
                        .buttonStyle(XOSIconPressButtonStyle())
                        .frame(maxWidth: .infinity)
                        .modifier(DockEditDragDropModifier(enabled: s.isHomeEditing, dockIndex: idx) { fromIdx, toIdx in
                            s.swapDockSlots(fromIdx, toIdx)
                        })
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            // Vrai verre dépoli comme le dock iOS, au lieu d'un fond plein stylisé.
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.white.opacity(s.isDark ? 0.14 : 0.35), lineWidth: 0.5)
            )
        }
    }

    private var dockAppPickerSheet: some View {
        let idx = selectedDockEditIndex ?? 0
        return ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(s.allAvailableApps, id: \.id) { (app: XOSAppItem) in
                    let isCurrent = s.dockAppIDs.indices.contains(idx) && s.dockAppIDs[idx] == app.id
                    Button {
                        XOSHaptics.light()
                        var copy = s.dockAppIDs
                        if let existing = copy.firstIndex(of: app.id), existing != idx {
                            copy.swapAt(existing, idx)
                        } else if copy.indices.contains(idx) {
                            copy[idx] = app.id
                        } else if copy.count < 4 {
                            copy.append(app.id)
                        }
                        s.setDockAppIDs(copy)
                        selectedDockEditIndex = nil
                        showDockPicker = false
                    } label: {
                        HStack(spacing: 12) {
                            XOSAppIconTile(
                                app: app,
                                label: s.appName(app),
                                size: 36,
                                shape: s.iconShape,
                                style: s.iconStyle,
                                accent: s.accentColor,
                                showLabel: false,
                                badgeCount: 0
                            )
                            Text(s.appName(app))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(s.isDark ? .white : .black)
                            Spacer()
                            if isCurrent {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(s.accentColor)
                                    .fontWeight(.semibold)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .xosCard(isDark: s.isDark, accent: isCurrent ? s.accentColor : s.accentColor.opacity(0.4), corner: 16, sharp: 4, glowIntensity: isCurrent ? 0.8 : 0.35)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
    }

    // MARK: - Helpers mode édition
    private func enterEditMode() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.snappy(duration: 0.34)) {
            s.isHomeEditing = true
        }
    }

    private func startWiggle() {
        // Timing réel du "jiggle mode" iOS : ~0.125s par demi-cycle, quasi linéaire (pas de spring).
        withAnimation(.easeInOut(duration: 0.125).repeatForever(autoreverses: true)) {
            wigglePhase.toggle()
        }
    }

    private func layoutDateText(_ d: Date) -> String {
        XOSFormatters.shortDateTime(d, localeID: s.language == .fr ? "fr_FR" : "en_US")
    }

    private func currentBatteryPercent() -> Int {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let raw = UIDevice.current.batteryLevel
        if raw < 0 { return 100 }
        return max(0, min(100, Int((raw * 100).rounded())))
    }

    private func timeString(_ d: Date) -> String {
        XOSFormatters.string(d, format: "HH:mm", localeID: s.language == .fr ? "fr_FR" : "en_US")
    }

    private func formatTimer(_ total: Int) -> String {
        let m = total / 60
        let sec = total % 60
        return String(format: "%02d:%02d", m, sec)
    }
}

struct XOSAppIconTile: View {
    let app: XOSAppItem
    let label: String
    let size: CGFloat
    let shape: XOSIconShape
    let style: XOSIconStyle
    let accent: Color
    let showLabel: Bool
    static func customIconName(for appID: String) -> String? {
        switch appID {
        case "settings": return "icon_settings"
        case "camera": return "icon_camera"
        case "photos": return "icon_photos"
        case "system": return "icon_system"
        case "xstore": return "icon_xstore"
        case "notes": return "icon_notes"
        case "clock": return "icon_clock"
        case "calculator": return "icon_calculator"
        case "xai": return "icon_xai"
        case "weather": return "icon_weather"
        case "browser": return "icon_browser"
        default: return nil
        }
    }

    var badgeCount: Int = 0

    var body: some View {
        let r = shape.radius(for: size)
        VStack(spacing: 6) {
            ZStack(alignment: .topTrailing) {
                ZStack {
                    if let assetName = Self.customIconName(for: app.id),
                       UIImage(named: assetName) != nil {
                        Image(assetName)
                            .resizable()
                            .scaledToFill()
                            .frame(width: size, height: size)
                            .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: r, style: .continuous)
                                    .stroke(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.30), Color.white.opacity(0.06)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 0.9
                                    )
                            )
                            .shadow(color: Color.black.opacity(0.35), radius: 5, y: 2)
                    } else {
                        iconBackground(radius: r)
                        Image(systemName: app.symbol)
                            .font(.system(size: size * 0.4, weight: .medium))
                            .foregroundStyle(iconForeground)
                    }
                }
                .frame(width: size, height: size)

                if badgeCount > 0 {
                    Text(badgeCount > 99 ? "99+" : "\(badgeCount)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, badgeCount > 9 ? 6 : 0)
                        .frame(minWidth: 20, minHeight: 20)
                        .background(Color.red, in: Capsule())
                        .overlay(Capsule().stroke(Color.black.opacity(0.18), lineWidth: 1))
                        .offset(x: 6, y: -6)
                        .transition(.scale(scale: 0.5).combined(with: .opacity))
                }
            }

            if showLabel {
                Text(label)
                    .font(.system(size: 11.5, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                    .frame(width: size + 16)
                    .opacity(0.92)
            }
        }
    }

    @ViewBuilder
    private func iconBackground(radius r: CGFloat) -> some View {
        let rect = RoundedRectangle(cornerRadius: r, style: .continuous)
        switch style {
        case .color:
            rect.fill(
                LinearGradient(
                    colors: [Color(hex: app.c1), Color(hex: app.c2)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                rect.stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.32), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            )
        case .accent:
            rect.fill(accent.opacity(0.22))
                .overlay(rect.stroke(accent.opacity(0.65), lineWidth: 1.1))
        case .glass:
            rect.fill(
                LinearGradient(
                    colors: [Color.black.opacity(0.42), Color.black.opacity(0.22)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                rect.stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.32), accent.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.1
                )
            )
        case .minimal:
            rect.fill(Color.primary.opacity(0.1))
                .overlay(rect.stroke(Color.primary.opacity(0.18), lineWidth: 1))
        }
    }

    private var iconForeground: Color {
        switch style {
        case .color, .glass: return .white
        case .accent: return accent
        case .minimal: return .primary
        }
    }
}

private struct DockEditDragDropModifier: ViewModifier {
    let enabled: Bool
    let dockIndex: Int
    let onSwap: (Int, Int) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content
                .onDrag { () -> NSItemProvider in
                    NSItemProvider(object: NSString(string: "dock:\(dockIndex)"))
                }
                .onDrop(of: [.text], isTargeted: nil) { providers in
                    guard let p = providers.first else { return false }
                    p.loadObject(ofClass: NSString.self) { obj, _ in
                        guard let str = obj as? String, str.hasPrefix("dock:"), let fromIdx = Int(str.dropFirst(5)) else { return }
                        DispatchQueue.main.async {
                            onSwap(fromIdx, dockIndex)
                        }
                    }
                    return true
                }
        } else {
            content
        }
    }
}


/// Effet d'appui tactile sur les icônes de l'Accueil et du Dock (façon iOS)
struct XOSIconPressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.88 : 1.0)
            .opacity(configuration.isPressed ? 0.90 : 1.0)
            .animation(.smooth(duration: 0.16), value: configuration.isPressed)
    }
}


extension HomeView {
    /// Contenu de la fenêtre centrale : nom modifiable, apps à ouvrir ou retirer
    @ViewBuilder
    var folderSheet: some View {
        if let fid = s.openFolderID, let folder = s.folders[fid] {
            let lookup = appLookup()
            VStack(spacing: 16) {
                TextField(
                    s.t("Nom du dossier", "Folder name"),
                    text: Binding(get: { s.folders[fid]?.name ?? "" }, set: { s.renameFolder(fid, to: $0) })
                )
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.center)

                if folder.appIDs.isEmpty {
                    Text(s.t("Glisse des apps ici depuis l'accueil.", "Drag apps here from the Home screen."))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 20)
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 3), spacing: 14) {
                    ForEach(folder.appIDs, id: \.self) { aid in
                        if let app = lookup[aid] {
                            VStack(spacing: 6) {
                                Button {
                                    s.openFolderID = nil
                                    s.openApp(app.id)
                                } label: {
                                    XOSAppIconTile(
                                        app: app,
                                        label: s.appName(app),
                                        size: 58,
                                        shape: s.iconShape,
                                        style: s.iconStyle,
                                        accent: s.accentColor,
                                        showLabel: s.showAppLabels,
                                        badgeCount: s.badgeCount(for: app.id)
                                    )
                                }
                                .buttonStyle(.plain)
                                Button {
                                    s.removeAppFromFolder(app.id, folder: fid)
                                } label: {
                                    Text(s.t("Retirer", "Remove"))
                                        .font(.caption2.weight(.semibold))
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(s.accentColor)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 6)
        }
    }
}

/// Tuile d'un dossier : aperçu des 4 premières apps dans une case
private struct XOSFolderTile: View {
    let folder: XOSFolder
    let lookup: [String: XOSAppItem]
    let size: CGFloat
    let isDark: Bool
    let accent: Color
    let showLabel: Bool

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.07))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(accent.opacity(0.5), lineWidth: 1)
                    )
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 4), GridItem(.flexible(), spacing: 4)], spacing: 4) {
                    ForEach(Array(folder.appIDs.prefix(4)), id: \.self) { aid in
                        if let app = lookup[aid] {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(LinearGradient(colors: [Color(hex: app.c1), Color(hex: app.c2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .overlay(
                                    Image(systemName: app.symbol)
                                        .font(.system(size: size * 0.12, weight: .semibold))
                                        .foregroundStyle(.white)
                                )
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
                .padding(size * 0.12)
            }
            .frame(width: size, height: size)
            if showLabel {
                Text(folder.name)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(isDark ? Color.white : Color.black)
                    .lineLimit(1)
                    .frame(width: size + 8)
            }
        }
    }
}
