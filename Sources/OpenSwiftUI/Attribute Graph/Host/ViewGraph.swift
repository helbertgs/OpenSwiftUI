//
// ViewGraph.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 19, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenSpatial
import Synchronization

/// A graph host for a view.
class ViewGraph: GraphHost {
    var accessibilityEnabled: Bool = false
    /// Whether the root view is centered in the proposed size, as SwiftUI does. When `false` it sits at the top-leading corner.
    var centersRootView: Bool = true
    var containerShape: Rectangle = .init()
    var defaultLayoutComputer: LayoutComputer = .init()
    //    weak var currentSceneResizeDelegate: ContentSizedSceneDelegate?
    //    weak var delegate: ViewGraphDelegate?
    //    static var eventGraphHost: EventGraphHost?

    var featuresDebugDescription: String = ""
    //    var gestureCategory: GestureCategory?
    //    var gestureDebug: GestureDebug.Data?
    //    var gesturePreferenceKeys: PreferenceKeys

    //    var graphDelegate: GraphDelegate?

    var graphIdentity: Int
    //    var nextUpdate: (views: ViewGraph.NextUpdate, gestures: ViewGraph.NextUpdate)

    var nextUpdateInterval: Double = 0

    var nextUpdateReasons: Set<Int> = .init()
    weak var parentHost: GraphHost?

    //    var preferenceBridge: PreferenceBridge?

    var proposedSize: Size3D
    var requestedOutputs: ViewGraph.Outputs
    //    var responderNode: ResponderNode?

    //    var rootGeometry: ViewGeometry

    var rootView: AnyAttribute
    let rootHitTestTree: Attribute<HitTestNode?>?
    //    var safeAreaInsets: _SafeAreaInsetsModifier

    var size: Size3D

    //    var sizeThatFitsObservers: ViewGraphGeometryObservers<SizeThatFitsMeasurer>

    var transform: AffineTransform3D

    var updateRequiredMainThread: Bool = true
    var viewGraphInputs: _GraphInputs

    //    static var viewRendererHost: ViewRendererHost?

    var zeroPoint: Point3D = .zero

    /// The host that draws the display lists (`_HostingView` or `ImageRendererHost`).
    weak var rendererHost: any ViewRendererHost?

    /// The error of the last ``renderDisplayList(_:asynchronously:time:nextTime:targetTimestamp:version:maxVersion:)``, if it failed.
    private(set) var lastRenderError: RenderingError?

    private(set) var lastUpdateTime: Double = 0

    private let environmentAttribute: Attribute<EnvironmentValues>
    private let proposedSizeAttribute: Attribute<Size3D>
    private let rootSizeAttribute: Attribute<Size3D>
    private let rootDisplayList: Attribute<DisplayList>
    private let rootLayoutComputer: Attribute<LayoutComputer>?
    private let layoutReference: RootLayoutReference
    private var lastDisplayList: DisplayList?
    private var displayListVersion = DisplayList.Version(value: 0)

    /// Replaces the environment at the root; whatever reads it updates.
    override func setEnvironment(_ environment: EnvironmentValues) {
        data.environment = environment
        environmentAttribute.wrappedValue = environment
        graph.flushPendingChanges()
    }

    func scrollViewDragAutoScrollIsEnabled() -> Bool {
        fatalError("not implemented yet")
    }

    func updateGraphPhase(oldParentPhase _: _GraphInputs.Phase?, newParentPhase _: _GraphInputs.Phase) {
        fatalError("not implemented yet")
    }

    /// Replaces the root view with a new value of the same type; the graph updates, it is not rebuilt.
    func setRootView<A: View>(_ rootView: A) {
        guard let attribute = self.rootView as? Attribute<A> else {
            fatalError("setRootView: the root view of this graph is not a \(A.self)")
        }
        attribute.wrappedValue = rootView
        graph.flushPendingChanges()
    }

    //    func sendEvents(_ events: [EventID : EventType], rootNode: ResponderNode, at: Time) -> GesturePhase<()> {
    //        fatalError("not implemented yet")
    //    }

    /// The list the root view draws, and its version.
    ///
    /// The version increases only when the list draws something different from the previous call: a graph that
    /// re-evaluated to the same picture keeps its version.
    func displayList() -> (DisplayList, DisplayList.Version) {
        let list = _GraphContext.withGraph(graph) { rootDisplayList.wrappedValue }
        if let last = lastDisplayList, last.isEquivalent(to: list) {
            return (last, displayListVersion)
        }
        lastDisplayList = list
        displayListVersion = .next()
        return (list, displayListVersion)
    }

    func resetEvents() {
        fatalError("not implemented yet")
    }

    init(updateGroup _: UpdateGroup, rootViewType _: (some View).Type, requestedOutputs _: ViewGraph.Outputs) {
        fatalError("not implemented yet")
    }

    /// Creates a graph for `rootView`.
    ///
    /// The root view is proposed `size` (set it with ``setProposedSize(_:)``), reports the size it takes, and is
    /// centered in the proposal. Nothing is evaluated until the first ``displayList()`` or ``updateOutputs(at:)``.
    ///
    /// - Parameters:
    ///   - rootView: The root view.
    ///   - environment: The environment at the root.
    ///   - size: The size the window proposes to the root. Zero until a host sets it.
    init<A>(
        rootView: A, environment: EnvironmentValues = EnvironmentValues(), size: Size3D = .zero,
        waker: LoopWaker? = nil,
    ) where A: View {
        let graph = Graph()
        let environmentAttribute = graph.input(name: "environment", environment)
        let base = _GraphInputs.makeRoot(
            graph: graph, environment: environmentAttribute, transaction: Transaction(),
        )
        let rootInputs = _ViewInputs.makeRoot(base: base, size: size)
        let proposedAttribute = rootInputs.size
        let rootAttribute = graph.input(name: "rootView", rootView)

        // The root's size and position read its own layout computer, which exists only after `_makeView`.
        let layoutReference = RootLayoutReference()
        let sizeAttribute = graph.rule(name: "root.size") { () -> Size3D in
            let proposed = proposedAttribute.wrappedValue
            return layoutReference.layoutComputer?.wrappedValue.sizeThatFits(ProposedViewSize(proposed))
                ?? .zero
        }
        let positionAttribute = graph.rule(name: "root.position") { () -> Point3D in
            guard layoutReference.centers else { return .zero }
            let proposed = proposedAttribute.wrappedValue
            let size = sizeAttribute.wrappedValue
            return Point3D(
                x: (proposed.width - size.width) / 2, y: (proposed.height - size.height) / 2, z: 0,
            )
        }
        var viewInputs = rootInputs
        viewInputs.size = sizeAttribute
        viewInputs.position = positionAttribute
        viewInputs.proposal = graph.rule(name: "root.proposal") {
            ProposedViewSize(proposedAttribute.wrappedValue)
        }

        let outputs = _GraphContext.withGraph(graph) {
            A._makeView(view: _GraphValue(attribute: rootAttribute), inputs: viewInputs)
        }
        layoutReference.layoutComputer = outputs.layoutComputer

        let globalSubgraph = Subgraph(graph: graph)
        let data = GraphHost.Data(
            environment: environment,
            globalSubgraph: globalSubgraph,
            graph: graph,
            hostPreferenceKeys: NoHostPreferenceKey(),
            inputs: base,
            isHiddenForReuse: false,
            isRemoved: false,
            phase: .inserted,
            rootSubgraph: Subgraph(graph: graph, parent: globalSubgraph),
            time: 0,
            transaction: Transaction(),
            transactionSeed: 0,
            updateSeed: 0,
        )
        graphIdentity = Self.nextIdentity()
        proposedSize = size
        requestedOutputs = .all
        self.rootView = rootAttribute
        self.size = size
        transform = .identity
        viewGraphInputs = base
        self.environmentAttribute = environmentAttribute
        proposedSizeAttribute = proposedAttribute
        rootSizeAttribute = sizeAttribute
        rootHitTestTree = outputs.hitTestTree
        rootDisplayList =
            outputs.displayList ?? graph.input(name: "root.displayList", DisplayList())
        rootLayoutComputer = outputs.layoutComputer
        self.layoutReference = layoutReference
        super.init(updateGroup: .main, data: data, waker: waker)
        layoutReference.centers = centersRootView
    }

    private static let identityCounter = Atomic<Int>(0)

    private static func nextIdentity() -> Int {
        identityCounter.add(1, ordering: .relaxed).newValue
    }

    /// The size `layoutComputer` takes for a proposal of `size` minus `insets` on every side, plus the insets again.
    static func sizeThatFits(_ size: Size3D, layoutComputer: LayoutComputer?, insets: EdgeInsets)
        -> Size3D
    {
        let proposal = ProposedViewSize(
            width: max(size.width - insets.leading - insets.trailing, 0),
            height: max(size.height - insets.top - insets.bottom, 0),
        )
        let content = (layoutComputer ?? LayoutComputer()).sizeThatFits(proposal)
        return Size3D(
            width: content.width + insets.leading + insets.trailing,
            height: content.height + insets.top + insets.bottom,
            depth: content.depth,
        )
    }

    /// The smallest size the root view takes: its answer to the zero proposal.
    func minimumSize() -> Size3D { sizeThatFits(proposal: .zero) }

    /// The size the root view prefers: its answer to the unspecified proposal.
    func idealSize() -> Size3D { sizeThatFits(proposal: .unspecified) }

    /// The largest size the root view takes: its answer to the infinite proposal.
    func maximumSize() -> Size3D { sizeThatFits(proposal: .infinity) }

    /// The size the root view takes for a proposal of `size`.
    func sizeThatFits(_ size: Size3D) -> Size3D {
        sizeThatFits(proposal: ProposedViewSize(size))
    }

    /// The size the root view takes for `proposal`, whose dimensions may be `nil` (the ideal size).
    func sizeThatFits(proposal: ProposedViewSize) -> Size3D {
        _GraphContext.withGraph(graph) {
            (rootLayoutComputer?.wrappedValue ?? defaultLayoutComputer).sizeThatFits(proposal)
        }
    }

    //    func scrapeContent() -> ScrapeableContent {
    //        fatalError("not implemented yet")
    //    }

    func timeDidChange() {
        fatalError("not implemented yet")
    }

    /// Brings the outputs up to date: flushes the pending changes and evaluates the layout and the display list.
    func updateOutputs(at: Double) {
        _GraphContext.withGraph(graph) {
            // The clock first: the rules that animate read it, and the deadlines that were reached become dirty.
            graph.setTime(at)
            graph.flushPendingChanges()
            size = rootSizeAttribute.wrappedValue
            _ = rootDisplayList.wrappedValue
        }
        lastUpdateTime = at
    }

    func viewDebugData() -> [_ViewDebug.Data] {
        fatalError("not implemented yet")
    }

    func prepareFeatures(expectedSize _: Int) {
        fatalError("not implemented yet")
    }

    /// The input events the window delivered, in order. Hit-testing and gestures (ADR 0003) replace the recording.
    private(set) var receivedInput: [InputEvent] = []

    /// Delivers one input event, in points, to the graph. For now it only records the event.
    func send(_ event: InputEvent) {
        receivedInput.append(event)
        inputRouter.handle(event, tree: hitTestTree())
    }

    /// Keeps what the gestures need between events.
    let inputRouter = InputRouter()

    /// The targets of the window as they are now, in points.
    func hitTestTree() -> HitTestTree {
        _GraphContext.withGraph(graph) {
            graph.flushPendingChanges()
            // Layout runs while the display list is built: a scroll view learns the size of its content there.
            _ = rootDisplayList.wrappedValue
            return HitTestTree(root: rootHitTestTree?.wrappedValue ?? nil)
        }
    }

    /// Sets the size the window proposes to the root view.
    func setProposedSize(_ proposedSize: Size3D) {
        guard proposedSize != self.proposedSize else { return }
        self.proposedSize = proposedSize
        proposedSizeAttribute.wrappedValue = proposedSize
        graph.flushPendingChanges()
    }

    func setContainerSize(_: Size3D) {
        fatalError("not implemented yet")
    }

    func explicitAlignment(of _: HorizontalAlignment, at _: Size3D) -> Double? {
        fatalError("not implemented yet")
    }

    func explicitAlignment(of _: VerticalAlignment, at _: Size3D) -> Double? {
        fatalError("not implemented yet")
    }

    /// Hands `displayList` to the host that draws it. `asynchronously` is ignored: the host draws on the main actor.
    ///
    /// - Returns: The time of the next update, which is `nextTime`. A failed render is kept in `lastRenderError`.
    func renderDisplayList(
        _ displayList: DisplayList, asynchronously _: Bool, time _: Double, nextTime: Double,
        targetTimestamp _: Double?, version _: DisplayList.Version, maxVersion _: DisplayList.Version,
    ) -> Double {
        lastRenderError = nil
        guard let host = rendererHost else { return nextTime }
        do {
            try host.render(displayList)
        } catch {
            lastRenderError = error
        }
        return nextTime
    }

    func setContainerShape(_: Rectangle) {
        fatalError("not implemented yet")
    }

    //    func setSafeAreaInsets(_ insets: [SafeAreaInsets.Element]) -> Bool {
    //        fatalError("not implemented yet")
    //    }

    func instantiateOutputs() {
        fatalError("not implemented yet")
    }

    func updateOutputsAsync(at _: Double) -> (list: DisplayList, version: DisplayList.Version)? {
        fatalError("not implemented yet")
    }

    func invalidateTransform() -> Bool {
        fatalError("not implemented yet")
    }

    func uninstantiateOutputs() {
        fatalError("not implemented yet")
    }

    //    func invalidateSceneRegions<A>(host: A.Type) where A: SceneRegionFeatureHost {
    //        fatalError("not implemented yet")
    //    }

    func requestImmediateUpdate() {
        fatalError("not implemented yet")
    }

    func updatePreferenceBridge(environment _: EnvironmentValues, deferredUpdate _: () -> Void) {
        fatalError("not implemented yet")
    }

    //    func setWindowResizeDelegate(_ sceneDelegate: ContentSizedSceneDelegate) {
    //        fatalError("not implemented yet")
    //    }

    func isHiddenForReuseDidChange() {
        fatalError("not implemented yet")
    }

    func windowDragGestureIsActive() -> Bool {
        fatalError("not implemented yet")
    }

    func invalidatePreferenceBridge() {
        fatalError("not implemented yet")
    }

    func observeWindowResizeProposal(_: Size3D) {
        fatalError("not implemented yet")
    }

    func invalidateRootContainerShape() {
        fatalError("not implemented yet")
    }

    func invalidateSystemReferenceAngle() -> Bool {
        fatalError("not implemented yet")
    }

    func stopObservingWindowResizeProposal(_: Size3D) {
        fatalError("not implemented yet")
    }

    //    func append<A>(feature: A) where A: ViewGraphFeature {
    //        fatalError("not implemented yet")
    //    }

    func setSize(_: Size3D) {
        fatalError("not implemented yet")
    }

    //    func hostKind() -> CustomEventTrace.InstantiationEventType.Kind {
    //        fatalError("not implemented yet")
    //    }

    func tearDown() {
        fatalError("not implemented yet")
    }

    func alignment(of _: VerticalAlignment, at _: Size3D) -> Double {
        fatalError("not implemented yet")
    }

    func alignment(of _: HorizontalAlignment, at _: Size3D) -> Double {
        fatalError("not implemented yet")
    }
}

/// A host preference key set for a graph that collects no host preferences.
struct NoHostPreferenceKey: HostPreferenceKey {}

/// Lets the root's size and position rules reach the layout computer that `_makeView` returns afterwards.
@MainActor
private final class RootLayoutReference {
    var layoutComputer: Attribute<LayoutComputer>?
    var centers = true
}
