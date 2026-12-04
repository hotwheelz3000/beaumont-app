import SwiftUI

struct ChatView: View {
    let engine: GameEngine

    var body: some View {
        let items = engine.items
        let lastOutgoing = items.lastIndex { if case .outgoing = $0.kind { return true } else { return false } }
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        row(item, index: index, items: items, lastOutgoing: lastOutgoing)
                            .transition(transition(for: item))
                    }
                    if let t = engine.typing {
                        TypingRow(info: engine.data.character(t))
                            .padding(.top, 6)
                            .transition(.scale(scale: 0.6, anchor: .bottomLeading).combined(with: .opacity))
                    }
                    Color.clear.frame(height: 10).id("bottom")
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .animation(.spring(response: 0.38, dampingFraction: 0.78), value: items.count)
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: engine.typing)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.bottom)
            .background(Color.white)
            .onChange(of: items.count) { scrollDown(proxy) }
            .onChange(of: engine.typing) { scrollDown(proxy) }
            .onChange(of: engine.panel) { scrollDown(proxy) }
        }
    }

    private func scrollDown(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.3)) { proxy.scrollTo("bottom", anchor: .bottom) }
    }

    private func transition(for item: ChatItem) -> AnyTransition {
        switch item.kind {
        case .incoming:
            .asymmetric(insertion: .scale(scale: 0.7, anchor: .bottomLeading).combined(with: .opacity), removal: .opacity)
        case .outgoing:
            .asymmetric(insertion: .scale(scale: 0.7, anchor: .bottomTrailing).combined(with: .opacity), removal: .opacity)
        default:
            .opacity
        }
    }

    private func sender(_ item: ChatItem?) -> String? {
        if case .incoming(let c, _, _, let chaos)? = item?.kind, !chaos { return c }
        return nil
    }

    @ViewBuilder
    private func row(_ item: ChatItem, index: Int, items: [ChatItem], lastOutgoing: Int?) -> some View {
        switch item.kind {
        case let .incoming(character, text, title, chaos):
            // Name on the first message of a run; avatar and tail on the last.
            let prev = index > 0 ? sender(items[index - 1]) : nil
            let next = index + 1 < items.count ? sender(items[index + 1]) : nil
            let first = chaos || prev != character
            let last = chaos || next != character
            IncomingRow(
                info: engine.data.character(character),
                text: text, title: title, chaos: chaos,
                sms: engine.data.smsCharacters.contains(character),
                showName: first, showAvatar: last
            )
            .padding(.top, first ? 8 : 2)
        case let .outgoing(text, time):
            VStack(alignment: .trailing, spacing: 2) {
                Text(text)
                    .font(.system(size: 15))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        BubbleShape(incoming: false, tail: true)
                            .fill(LinearGradient(colors: [Color(hex: "#2a8cff"), .imsgBlue], startPoint: .top, endPoint: .bottom))
                    )
                    .frame(maxWidth: 290, alignment: .trailing)
                if index == lastOutgoing {
                    Text("Delivered \(time)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.label2)
                        .padding(.trailing, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.top, 8)
        case let .system(text):
            Text(text)
                .font(.system(size: 12.5))
                .foregroundStyle(Color(hex: "#6c6c70"))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 18)
                .padding(.vertical, 6)
        case let .date(text):
            let alarm = text.contains("CHAOS") || text.contains("CRISIS")
            Text(text)
                .font(.system(size: alarm ? 10.5 : 11, weight: alarm ? .heavy : .semibold))
                .tracking(alarm ? 0.8 : 0)
                .foregroundStyle(alarm ? Color.imsgRed : Color.label2)
                .padding(.horizontal, alarm ? 10 : 0)
                .padding(.vertical, alarm ? 4 : 0)
                .background {
                    if alarm { Capsule().fill(Color.imsgRed.opacity(0.1)) }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 18)
                .padding(.bottom, 4)
        }
    }
}

private struct IncomingRow: View {
    let info: CharacterInfo
    let text: String
    let title: String?
    let chaos: Bool
    let sms: Bool
    let showName: Bool
    let showAvatar: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if showName {
                Text(info.name)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.label2)
                    .padding(.leading, 46)
            }
            HStack(alignment: .bottom, spacing: 8) {
                Avatar(info: info, size: 28)
                    .opacity(showAvatar ? 1 : 0)
                bubble
                Spacer(minLength: 40)
            }
        }
    }

    @ViewBuilder
    private var bubble: some View {
        if chaos {
            VStack(alignment: .leading, spacing: 6) {
                if let title {
                    HStack(spacing: 5) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color.imsgRed)
                        Text(title)
                            .font(.system(size: 16, weight: .bold))
                    }
                }
                Text(text).font(.system(size: 15))
            }
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(BubbleShape(incoming: true, tail: true).fill(Color(hex: "#fff0f0")))
            .overlay(BubbleShape(incoming: true, tail: true).stroke(Color.imsgRed.opacity(0.8), lineWidth: 1.2))
            .shadow(color: Color.imsgRed.opacity(0.25), radius: 10, y: 3)
        } else {
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(.black)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    BubbleShape(incoming: true, tail: showAvatar)
                        .fill(sms ? Color(hex: "#d4efda") : Color.imsgGray)
                )
        }
    }
}

private struct TypingRow: View {
    let info: CharacterInfo

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Avatar(info: info, size: 28)
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { i in
                        let phase = sin((t * 2 * .pi / 1.1) - Double(i) * 0.7)
                        Circle()
                            .fill(Color.label2)
                            .frame(width: 8, height: 8)
                            .opacity(0.45 + 0.55 * max(0, phase))
                            .offset(y: -3 * max(0, phase))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(BubbleShape(incoming: true, tail: true).fill(Color.imsgGray))
            }
            Spacer()
        }
    }
}
