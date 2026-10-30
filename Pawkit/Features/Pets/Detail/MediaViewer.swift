import SwiftUI

/// Una pieza de la galería: foto del catálogo de assets o video del bundle.
enum GalleryMedia: Hashable {
    case photo(String)
    case video(String)

    var isVideo: Bool {
        if case .video = self { true } else { false }
    }
}

/// Visor a pantalla completa de la galería: desliza entre fotos y videos, zoom con pellizco o
/// doble toque, y se cierra con la X o deslizando hacia abajo.
struct MediaViewer: View {
    struct Start: Identifiable {
        let id = UUID()
        let index: Int
    }

    let media: [GalleryMedia]
    @State var index: Int

    @Environment(\.dismiss) private var dismiss
    @State private var dismissOffset: CGFloat = 0
    @State private var isZoomed = false

    private static let dismissDistance: CGFloat = 120

    var body: some View {
        ZStack {
            Color.black
                .opacity(1 - min(abs(dismissOffset) / 500, 0.6))
                .ignoresSafeArea()

            TabView(selection: $index) {
                ForEach(media.indices, id: \.self) { position in
                    page(for: media[position], isCurrent: position == index)
                        .tag(position)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
            .offset(y: dismissOffset)
            .simultaneousGesture(dismissDrag)
        }
        .overlay(alignment: .top) { topBar }
        .statusBarHidden()
        .onChange(of: index) { isZoomed = false }
    }

    @ViewBuilder
    private func page(for item: GalleryMedia, isCurrent: Bool) -> some View {
        switch item {
        case .photo(let name):
            ZoomablePhoto(name: name, isZoomed: isCurrent ? $isZoomed : .constant(false))
        case .video(let resource):
            LoopingVideoView(resource: resource, isPlaying: isCurrent, fills: false)
        }
    }

    private var topBar: some View {
        HStack {
            Text(verbatim: "\(index + 1) / \(media.count)")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.white.opacity(0.15), in: Capsule())
            Spacer()
            if case .photo(let name) = media[index] {
                ShareLink(item: Image(name), preview: SharePreview(Text("Photo"), image: Image(name))) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(.white.opacity(0.15), in: Circle())
                }
                .accessibilityLabel(Text("Share"))
            }
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.15), in: Circle())
            }
            .accessibilityLabel(Text("Close"))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .opacity(dismissOffset == 0 ? 1 : 0)
        .animation(.easeOut(duration: 0.15), value: dismissOffset == 0)
    }

    /// Arrastre vertical para cerrar (solo sin zoom y si el gesto es más vertical que horizontal).
    private var dismissDrag: some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { value in
                guard !isZoomed, abs(value.translation.height) > abs(value.translation.width) else { return }
                dismissOffset = value.translation.height
            }
            .onEnded { value in
                guard !isZoomed else { return }
                if abs(value.translation.height) > Self.dismissDistance {
                    dismiss()
                } else {
                    withAnimation(.spring(duration: 0.3)) { dismissOffset = 0 }
                }
            }
    }
}

/// Foto ajustada a la pantalla con zoom (pellizco o doble toque) y desplazamiento con zoom.
private struct ZoomablePhoto: View {
    let name: String
    @Binding var isZoomed: Bool

    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    private static let maxScale: CGFloat = 4
    private static let doubleTapScale: CGFloat = 2.5

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .scaleEffect(scale)
            .offset(offset)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(magnify)
            .simultaneousGesture(scale > 1 ? pan : nil)
            .onTapGesture(count: 2) {
                withAnimation(.spring(duration: 0.35)) {
                    if scale > 1 { reset() } else { setScale(Self.doubleTapScale) }
                }
            }
            .onChange(of: isZoomed) { _, zoomed in
                if !zoomed, scale > 1 { withAnimation(.spring(duration: 0.3)) { reset() } }
            }
            .accessibilityLabel(Text("Photo"))
    }

    private var magnify: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                setScale(min(max(lastScale * value.magnification, 1), Self.maxScale))
            }
            .onEnded { _ in
                lastScale = scale
                if scale <= 1.01 { withAnimation(.spring(duration: 0.3)) { reset() } }
            }
    }

    private var pan: some Gesture {
        DragGesture()
            .onChanged { value in
                offset = CGSize(width: lastOffset.width + value.translation.width,
                                height: lastOffset.height + value.translation.height)
            }
            .onEnded { _ in lastOffset = offset }
    }

    private func setScale(_ value: CGFloat) {
        scale = value
        isZoomed = value > 1
    }

    private func reset() {
        scale = 1
        lastScale = 1
        offset = .zero
        lastOffset = .zero
        isZoomed = false
    }
}
