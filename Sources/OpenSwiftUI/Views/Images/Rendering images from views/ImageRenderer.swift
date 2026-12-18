//
// ImageRenderer.swift
// OpenSwiftUI
//
// Created by Helbert Gomes on Jan 26, 2026.
// Licensed under the MIT License. See LICENSE in the project root for license information.
// SPDX-License-Identifier: MIT

import Foundation
import OpenCombine
import OpenSpatial

/// An object that creates images from OpenSwiftUI views.
///
/// Use `ImageRenderer` to export bitmap image data from a OpenSwiftUI view. You
/// initialize the renderer with a view, then render images on demand,
/// either by calling the ``render(rasterizationScale:renderer:)`` method, or
/// by using the renderer's properties to create a
/// <doc://com.apple.documentation/documentation/CoreGraphics/CGImage>,
/// <doc://com.apple.documentation/documentation/AppKit/NSImage>, or
/// <doc://com.apple.documentation/documentation/UIKit/UIImage>.
///
/// By drawing to a ``Canvas`` and exporting with an `ImageRenderer`,
/// you can generate images from any progammatically-rendered content, like
/// paths, shapes, gradients, and more. You can also render standard OpenSwiftUI
/// views like ``Text`` views, or containers of multiple view types.
///
/// The following example uses a private `createAwardView(forUser:date:)` method
/// to create a game app's view of a trophy symbol with a user name and date.
/// This view combines a ``Canvas`` that applies a shadow filter with
/// two ``Text`` views into a ``VStack``. A ``Button`` allows the person to
/// save this view. The button's action uses an `ImageRenderer` to rasterize a
/// `CGImage` and then calls a private `uploadAchievementImage(_:)` method to
/// encode and upload the image.
///
///     var body: some View {
///         let trophyAndDate = createAwardView(forUser: playerName,
///                                              date: achievementDate)
///         VStack {
///             trophyAndDate
///             Button("Save Achievement") {
///                 let renderer = ImageRenderer(content: trophyAndDate)
///                 if let image = renderer.cgImage {
///                     uploadAchievementImage(image)
///                 }
///             }
///         }
///     }
///
///     private func createAwardView(forUser: String, date: Date) -> some View {
///         VStack {
///             Image(systemName: "trophy")
///                 .resizable()
///                 .frame(width: 200, height: 200)
///                 .frame(maxWidth: .infinity, maxHeight: .infinity)
///                 .shadow(color: .mint, radius: 5)
///             Text(playerName)
///                 .font(.largeTitle)
///             Text(achievementDate.formatted())
///         }
///         .multilineTextAlignment(.center)
///         .frame(width: 200, height: 290)
///     }
///
/// ![A large trophy symbol, drawn with a mint-colored shadow. Below this, a
/// user name and the date and time. At the bottom, a button with the title
/// Save Achievement allows people to save and upload an image of this
/// view.](ImageRenderer-1)
///
/// Because `ImageRenderer` conforms to
/// <doc://com.apple.documentation/documentation/Combine/ObservableObject>, you
/// can use it to produce a stream of images as its properties change. Subscribe
/// to the renderer's ``ImageRenderer/objectWillChange`` publisher, then use the
/// renderer to rasterize a new image each time the subscriber receives an
/// update.
///
/// - Important: `ImageRenderer` output only includes views that OpenSwiftUI renders,
/// such as text, images, shapes, and composite views of these types. It
/// does not render views provided by native platform frameworks (AppKit and
/// UIKit) such as web views, media players, and some controls. For these views,
/// `ImageRenderer` displays a placeholder image, similar to the behavior of
/// ``View/drawingGroup(opaque:colorMode:)``.
///
/// ### Rendering to a PDF context
///
/// The ``render(rasterizationScale:renderer:)`` method renders the specified
/// view to any
/// <doc://com.apple.documentation/documentation/CoreGraphics/CGContext>. That
/// means you aren't limited to creating a rasterized `CGImage`. For
/// example, you can generate PDF data by rendering to a PDF context. The
/// resulting PDF maintains resolution-independence for supported members of the
/// view hierarchy, such as text, symbol images, lines, shapes, and fills.
///
/// The following example uses the `createAwardView(forUser:date:)` method from
/// the previous example, and exports its contents as an 800-by-600 point PDF to
/// the file URL `renderURL`. It uses the `size` parameter sent to the
/// rendering closure to center the `trophyAndDate` view vertically and
/// horizontally on the page.
///
///     var body: some View {
///         let trophyAndDate = createAwardView(forUser: playerName,
///                                             date: achievementDate)
///         VStack {
///             trophyAndDate
///             Button("Save Achievement") {
///                 let renderer = ImageRenderer(content: trophyAndDate)
///                 renderer.render { size, renderer in
///                     var mediaBox = CGRect(origin: .zero,
///                                           size: CGSize(width: 800, height: 600))
///                     guard let consumer = CGDataConsumer(url: renderURL as CFURL),
///                           let pdfContext =  CGContext(consumer: consumer,
///                                                       mediaBox: &mediaBox, nil)
///                     else {
///                         return
///                     }
///                     pdfContext.beginPDFPage(nil)
///                     pdfContext.translateBy(x: mediaBox.size.width / 2 - size.width / 2,
///                                            y: mediaBox.size.height / 2 - size.height / 2)
///                     renderer(pdfContext)
///                     pdfContext.endPDFPage()
///                     pdfContext.closePDF()
///                 }
///             }
///         }
///     }
///
/// ### Creating an image from drawing instructions
///
/// `ImageRenderer` makes it possible to create a custom image by drawing into a
/// ``Canvas``, rendering a `CGImage` from it, and using that to initialize an
/// ``Image``. To simplify this process, use the `Image`
/// initializer ``Image/init(size:label:opaque:colorMode:renderer:)``, which
/// takes a closure whose argument is a ``GraphicsContext`` that you can
/// directly draw into.
public final class ImageRenderer<Content: View>: OpenCombine.ObservableObject {
    /// An error that prevents a preview from producing an image.
    @_spi(Preview) public enum PreviewError: Swift.Error, Equatable {
        /// The content has no finite, positive size.
        case emptySize
        /// The software renderer returned a pixel format not supported by previews.
        case unsupportedPixelFormat
    }

    // MARK: - Creating an image renderer

    /// Creates a renderer object with a source content view.
    ///
    /// - Parameter view: A ``View`` to render.
    @MainActor public init(content view: Content) {
        content = view
        viewGraph = ViewGraph(rootView: view)
        viewGraph.graph.onNeedsUpdate = { [weak self] in self?.contentWasInvalidated() }
    }

    // MARK: - Providing the source view

    /// The root view rendered by this image renderer.
    @MainActor public final var content: Content {
        willSet { willChange() }
        didSet { updateGraph { $0.setRootView(content) } }
    }

    // MARK: - Accessing renderer properties

    /// The size proposed to the root view.
    ///
    /// The default value of this property, ``ProposedViewSize/unspecified``,
    /// produces an image that matches the original view size. You can provide
    /// a custom ``ProposedViewSize`` to override the view's size in one or
    /// both dimensions.
    @MainActor public final var proposedSize: ProposedViewSize = .unspecified {
        willSet { if newValue != proposedSize { willChange() } }
    }

    /// The scale at which to render the image.
    ///
    /// This value is a ratio of view points to image pixels. This relationship
    /// means that values greater than `1.0` create an image larger than the
    /// original content view, and less than `1.0` creates a smaller image. The
    /// following example shows a 100 x 50 rectangle view and an image rendered
    /// from it with a `scale` of `2.0`, resulting in an image size of
    /// 200 x 100.
    ///
    ///     let rectangle = Rectangle()
    ///         .frame(width: 100, height: 50)
    ///     let renderer = ImageRenderer(content: rectangle)
    ///     renderer.scale = 2.0
    ///     if let rendered = renderer.cgImage {
    ///         print("Scaled image: \(rendered.width) x \(rendered.height)")
    ///     }
    ///     // Prints "Scaled image: 200 x 100"
    ///
    /// The default value of this property is `1.0`.
    @MainActor public final var scale: Double = 1.0 {
        willSet { if newValue != scale { willChange() } }
        didSet { if scale != oldValue { updateScale() } }
    }

    /// A Boolean value that indicates whether the alpha channel of the image is
    /// fully opaque.
    ///
    /// Setting this value to `true`, meaning the alpha channel is opaque, may
    /// improve performance. Don't render non-opaque pixels to a renderer
    /// declared as opaque. This property defaults to `false`.
    @MainActor public final var isOpaque: Bool = false {
        willSet { if newValue != isOpaque { willChange() } }
    }

    /// The working color space and storage format of the image.
    @MainActor public final var colorMode: ColorRenderingMode = .nonLinear {
        willSet { if newValue != colorMode { willChange() } }
    }

    /// The allowed dynamic range of the image, or nil to mark that the
    /// dynamic range of the image should be unrestricted. This
    /// property defaults to `sdr`, i.e. HDR content will be tone
    /// mapped to SDR.
    @MainActor public final var allowedDynamicRange: Image.DynamicRange? = nil

    // MARK: - Rendering images

    /// The current contents of the view, rasterized as a Core Graphics image.
    ///
    /// The renderer notifies its `objectWillChange` publisher when
    /// the contents of the image may have changed.
    ///
    /// There is no frame loop: each read updates the graph of the content with ``proposedSize``, rasterizes it once
    /// with ``scale``, ``isOpaque`` and ``colorMode`` (software backend), and returns an image that carries the
    /// pixels. The image is `nil` when the content has no size to draw. A view that is `size` points big gives an
    /// image of `size * scale` pixels.
    @MainActor public final var image: Image? {
        try? renderPreviewImage()
    }

    /// Rasterizes the content for a preview and reports rendering failures.
    ///
    /// - Throws: ``PreviewError/emptySize`` if the content has no drawable
    ///   size, or the underlying software renderer error if rasterization fails.
    @_spi(Preview) @MainActor public final func renderPreviewImage() throws -> Image {
        let (graphicsImage, _) = try rasterizePreview()
        return Image(graphicsImage: graphicsImage, decorative: true)
    }

    /// Rasterizes a preview into pixels and their interpretation metadata.
    ///
    /// - Parameters:
    ///   - generation: The generation assigned to the preview session.
    ///   - sequence: The frame sequence assigned by the caller.
    /// - Throws: A preview or software renderer error if rendering fails.
    @_spi(Preview) @MainActor public final func renderPreviewFrame(
        generation: UInt64,
        sequence: UInt64
    ) throws -> PreviewRasterFrame {
        let (graphicsImage, size) = try rasterizePreview()
        guard graphicsImage.pixelFormat == .rgba8Premultiplied else {
            throw PreviewError.unsupportedPixelFormat
        }
        return PreviewRasterFrame(image: graphicsImage, pointSize: size, generation: generation, sequence: sequence)
    }

    /// Rasterizes the current display list with the software backend.
    @MainActor private func rasterizePreview() throws -> (GraphicsImage, Size3D) {
        guard let rendered = renderContent() else { throw PreviewError.emptySize }
        let (width, height) = try DisplayListTraversal.pixelSize(of: rendered.size, scale: scale)
        try PreviewRasterFrame.validateSize(width: width, height: height)
        let host = ImageRendererHost(
            size: rendered.size, scale: scale, isOpaque: isOpaque, colorMode: colorMode,
        )
        host.attach(viewGraph)
        self.host = host
        let graphicsImage = try host.rasterize(rendered.list)
        return (graphicsImage, rendered.size)
    }

    /// Draws the renderer's current contents to an arbitrary Core Graphics
    /// context.
    ///
    /// Use this method to rasterize the renderer's content to a
    /// <doc://com.apple.documentation/documentation/CoreGraphics/CGContext>
    /// you provide. The `renderer` closure receives two parameters: the current
    /// size of the view, and a function that renders the view to your
    /// `CGContext`. Implement the closure to provide a suitable `CGContext`,
    /// then invoke the function to render the content to that context.
    ///
    /// - Parameters:
    ///   - rasterizationScale: The scale factor for converting user
    ///     interface points to pixels when rasterizing parts of the
    ///     view that can't be represented as native Core Graphics drawing
    ///     commands.
    ///   - renderer: The closure that sets up the Core Graphics context and
    ///     renders the view. This closure receives two parameters: the size of
    ///     the view and a function that you invoke in the closure to render the
    ///     view at the reported size. This function takes a
    ///     <doc://com.apple.documentation/documentation/CoreGraphics/CGContext>
    ///     parameter, and assumes a bottom-left coordinate space origin.
    ///
    /// Nothing is rasterized: the draw function records the display list of the view into the context you give it, as
    /// one layer, so shapes, text and fills stay vector content of your context. `rasterizationScale` is accepted
    /// and ignored for that reason.
    ///
    /// - Note: This differs from Apple's: the closure receives a ``GraphicsContext`` with a top-left origin and a
    ///   y axis that points down, not a `CGContext` with a bottom-left origin.
    ///
    /// When the view has no size to draw, the closure is called with a zero size and a draw function that does
    /// nothing.
    @MainActor public final func render(
        rasterizationScale _: Double = 1, renderer: (Size3D, (GraphicsContext) -> Void) -> Void,
    ) {
        guard let rendered = renderContent() else {
            renderer(.zero) { _ in }
            return
        }
        let list = rendered.list
        renderer(rendered.size) { context in
            context.recordDisplayList(list)
        }
    }

    // MARK: - Producing a stream of images

    /// If observers of this observed object should be notified when the
    /// produced image changes.
    public final var isObservationEnabled: Bool = false

    /// A publisher that informs subscribers of changes to the image.
    ///
    /// The renderer's
    /// <doc://com.apple.documentation/documentation/Combine/ObservableObject/ObjectWillChangePublisher>
    /// publishes `Void` elements.
    /// Subscribers should interpret any event as indicating that the contents
    /// of the image may have changed.
    public final let objectWillChange: PassthroughSubject<Void, Never> = .init()

    /// The type of publisher that emits before the object has changed.
    public typealias ObjectWillChangePublisher = PassthroughSubject<Void, Never>

    // MARK: - Graph

    /// The graph of ``content``.
    let viewGraph: ViewGraph

    /// The host that rasterized the last image. It owns nothing but the parameters of that image.
    @MainActor private var host: ImageRendererHost?

    /// Whether the renderer already told its observers that the image may have changed since the last read.
    @MainActor private var isDirty = false

    /// Whether the renderer itself is changing the graph, so that the graph's own notification is not a change.
    @MainActor private var isUpdatingGraph = false

    /// Tells the observers that the image may change, before it does.
    @MainActor private func willChange() {
        isDirty = true
        objectWillChange.send()
    }

    /// The graph was invalidated from inside (a state of the content changed). One notification per read.
    @MainActor private func contentWasInvalidated() {
        guard !isUpdatingGraph, !isDirty else { return }
        willChange()
    }

    @MainActor private func updateGraph(_ update: (ViewGraph) -> Void) {
        isUpdatingGraph = true
        defer { isUpdatingGraph = false }
        update(viewGraph)
    }

    @MainActor private func updateScale() {
        updateGraph { graph in
            var environment = graph.data.environment
            environment.displayScale = scale
            graph.setEnvironment(environment)
        }
    }

    /// Brings the graph up to date with ``proposedSize`` and returns what it draws and how big the view is.
    @MainActor private func renderContent() -> (list: DisplayList, size: Size3D)? {
        isUpdatingGraph = true
        defer {
            isUpdatingGraph = false
            isDirty = false
        }
        viewGraph.updateOutputs(at: 0)
        let size = viewGraph.sizeThatFits(proposal: proposedSize)
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
            return nil
        }
        viewGraph.setProposedSize(size)
        viewGraph.updateOutputs(at: 0)
        return (viewGraph.displayList().0, size)
    }
}
