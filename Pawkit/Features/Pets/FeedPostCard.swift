import SwiftUI

/// Publicación a pantalla completa: la imagen ocupa toda la tarjeta y la mitad inferior se
/// desenfoca de forma progresiva con un degradado oscuro encima, donde van el texto y los productos.
struct FeedPostCard: View {
    let post: FeedPost

    @State private var page = 0
    @State private var captionExpanded = false

    /// Desde qué fracción de la altura empieza el desenfoque.
    private static let blurStart: CGFloat = 0.64

    var body: some View {
        carousel
            .overlay {
                // Degradado oscuro sobre la parte desenfocada para el contraste del texto blanco.
                LinearGradient(stops: [
                    .init(color: .black.opacity(0), location: Self.blurStart - 0.1),
                    .init(color: .black.opacity(0.5), location: 1),
                ], startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)
            }
            .overlay(alignment: .top) { header }
            .overlay(alignment: .bottom) { footer }
            .cardStyle(cornerRadius: 28)
    }

    private var carousel: some View {
        TabView(selection: $page) {
            ForEach(Array(post.slides.enumerated()), id: \.element.id) { index, slide in
                FeedSlideView(slide: slide)
                    .progressiveBlur(from: Self.blurStart, maxRadius: 28)
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: post.author.name)
                .font(.headline)
            Text(post.date, format: .relative(presentation: .named))
                .font(.subheadline)
                .opacity(0.8)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(LinearGradient(colors: [.black.opacity(0.35), .clear],
                                   startPoint: .top, endPoint: .bottom))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 14) {
            if post.slides.count > 1 {
                HStack(spacing: 6) {
                    ForEach(post.slides.indices, id: \.self) { index in
                        Circle()
                            .fill(.white.opacity(index == page ? 1 : 0.45))
                            .frame(width: 7, height: 7)
                    }
                }
                .frame(maxWidth: .infinity)
            }

            VStack(alignment: .leading, spacing: 6) {
                if let pet = post.pet {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: pet.name)
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                        Text(pet.breed)
                            .font(.subheadline.weight(.medium))
                            .opacity(0.85)
                    }
                    .foregroundStyle(.white)
                }
                caption
            }
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 20)
    }

    private var caption: some View {
        Button {
            withAnimation(.snappy) { captionExpanded.toggle() }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(post.caption)
                    .lineLimit(captionExpanded ? nil : 1)
                    .multilineTextAlignment(.leading)
                if !captionExpanded {
                    Text("more").opacity(0.7)
                }
            }
            .font(.body)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
    }
}

/// Imagen de la publicación: un video o, si no hay, una ilustración.
private struct FeedSlideView: View {
    let slide: FeedSlide

    var body: some View {
        if let video = slide.video {
            LoopingVideoView(resource: video)
        } else {
            illustration
        }
    }

    private var illustration: some View {
        ZStack {
            LinearGradient(colors: slide.colors, startPoint: .topLeading, endPoint: .bottomTrailing)

            IconlyImage(.paw, style: .bold, size: 140)
                .foregroundStyle(.white.opacity(0.12))
                .rotationEffect(.degrees(-20))
                .offset(x: 120, y: -150)
            IconlyImage(.paw, style: .bold, size: 110)
                .foregroundStyle(.white.opacity(0.1))
                .rotationEffect(.degrees(18))
                .offset(x: -110, y: 170)

            // Ilustración y título en la mitad superior, que queda nítida.
            VStack(spacing: 8) {
                Image(systemName: slide.symbol)
                    .font(.system(size: 120, weight: .bold))
                    .foregroundStyle(.white.opacity(0.95))
                    .shadow(color: .black.opacity(0.15), radius: 20, y: 10)
                if let headline = slide.headline {
                    Text(headline)
                        .font(.system(size: 36, weight: .black, design: .rounded))
                    if let subheadline = slide.subheadline {
                        Text(subheadline)
                            .font(.title3.weight(.heavy).italic())
                    }
                }
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
            .frame(maxHeight: .infinity, alignment: .top)
            .padding(.top, 90)
        }
    }
}
