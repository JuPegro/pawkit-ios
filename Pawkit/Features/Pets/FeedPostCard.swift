import SwiftUI

struct FeedPostCard: View {
    let post: FeedPost

    @Environment(CartStore.self) private var cart
    @State private var page = 0
    @State private var captionExpanded = false
    @State private var addedCount = 0

    private var currentSlide: FeedSlide { post.slides[page] }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(16)
            carousel
            productStrip
                .padding(.vertical, 14)
        }
        .background {
            // El fondo de la tarjeta toma el color de la imagen visible.
            ZStack {
                Color(white: 0.16)
                LinearGradient(colors: currentSlide.colors.map { $0.opacity(0.55) },
                               startPoint: .top, endPoint: .bottom)
            }
            .animation(.easeInOut, value: page)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
        .sensoryFeedback(.increase, trigger: addedCount)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Text(verbatim: post.author.initials)
                .font(.headline.weight(.bold))
                .foregroundStyle(post.author.color)
                .frame(width: 48, height: 48)
                .background(.white, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: post.author.name)
                    .font(.headline)
                Text(post.date, format: .relative(presentation: .named))
                    .font(.subheadline)
                    .opacity(0.7)
            }
            Spacer()
            Image(systemName: "ellipsis")
                .font(.headline)
        }
        .foregroundStyle(.white)
    }

    private var carousel: some View {
        TabView(selection: $page) {
            ForEach(Array(post.slides.enumerated()), id: \.element.id) { index, slide in
                FeedSlideView(slide: slide)
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .frame(height: 420)
        .overlay(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 12) {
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
                caption
            }
            .padding(.horizontal, 16)
            .padding(.top, 40)
            .padding(.bottom, 14)
            .background(LinearGradient(colors: [.clear, .black.opacity(0.45)],
                                       startPoint: .top, endPoint: .bottom))
            .allowsHitTesting(true)
        }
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

    private var productStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(post.products) { product in
                    Button {
                        cart.add(product)
                        addedCount += 1
                    } label: {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(.white)
                                .frame(width: 56, height: 56)
                                .overlay {
                                    Image(systemName: product.symbol)
                                        .font(.title2)
                                        .foregroundStyle(product.tint)
                                }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(product.name)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Text(product.price.pesos)
                                    .font(.subheadline)
                            }
                            .foregroundStyle(.white)
                        }
                        .padding(8)
                        .padding(.trailing, 8)
                        .frame(width: 250, alignment: .leading)
                        // Vidrio oscurecido para que el texto blanco se lea sobre cualquier color.
                        .glassBackground(in: RoundedRectangle(cornerRadius: 20, style: .continuous),
                                         tint: .black.opacity(0.3))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Adds to cart"))
                }
            }
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
    }
}

private struct FeedSlideView: View {
    let slide: FeedSlide

    var body: some View {
        ZStack {
            LinearGradient(colors: slide.colors, startPoint: .topLeading, endPoint: .bottomTrailing)

            IconlyImage(.paw, style: .bold, size: 140)
                .foregroundStyle(.white.opacity(0.1))
                .rotationEffect(.degrees(-20))
                .offset(x: 120, y: -130)
            IconlyImage(.paw, style: .bold, size: 90)
                .foregroundStyle(.white.opacity(0.08))
                .rotationEffect(.degrees(18))
                .offset(x: -130, y: 90)

            Image(systemName: slide.symbol)
                .font(.system(size: 150, weight: .bold))
                .foregroundStyle(.white.opacity(0.95))
                .shadow(color: .black.opacity(0.15), radius: 20, y: 10)
                .offset(y: slide.headline == nil ? 0 : -40)

            if let headline = slide.headline {
                VStack(spacing: 2) {
                    Text(headline)
                        .font(.system(size: 38, weight: .black, design: .rounded))
                    if let subheadline = slide.subheadline {
                        Text(subheadline)
                            .font(.title3.weight(.heavy).italic())
                    }
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 90)
            }
        }
    }
}
