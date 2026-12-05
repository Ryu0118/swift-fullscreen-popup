import SwiftUI
import UIKit

extension View {
    func animatableFullScreenCover(
        isPresented: Binding<Bool>,
        duration nanoseconds: UInt64,
        delay: UInt64? = nil,
        content: @escaping () -> some View,
        onAppear: @escaping () -> Void,
        onDisappear: @escaping () -> Void
    ) -> some View {
        modifier(
            AnimatableFullScreenViewModifier(
                isPresented: isPresented,
                duration: nanoseconds,
                delay: delay,
                fullScreenContent: content,
                onAppear: onAppear,
                onDisappear: onDisappear
            )
        )
    }

    func animatableFullScreenCover<Item: Identifiable & Equatable>(
        item: Binding<Item?>,
        duration nanoseconds: UInt64,
        delay: UInt64? = nil,
        content: @escaping (Item) -> some View,
        onAppear: @escaping () -> Void,
        onDisappear: @escaping () -> Void
    ) -> some View {
        modifier(
            AnimatableFullScreenItemViewModifier(
                item: item,
                duration: nanoseconds,
                delay: delay,
                fullScreenContent: content,
                onAppear: onAppear,
                onDisappear: onDisappear
            )
        )
    }
}

private struct AnimatableFullScreenItemViewModifier<FullScreenContent: View, Item: Identifiable & Equatable>: ViewModifier {
    @Binding var isUserInstructToPresentItem: Item?
    @State var isActualPresented: Item?

    let nanoseconds: UInt64
    let delay: UInt64?
    let fullScreenContent: (Item) -> (FullScreenContent)
    let onAppear: () -> Void
    let onDisappear: () -> Void

    init(
        item: Binding<Item?>,
        duration nanoseconds: UInt64,
        delay: UInt64?,
        fullScreenContent: @escaping (Item) -> FullScreenContent,
        onAppear: @escaping () -> Void,
        onDisappear: @escaping () -> Void
    ) {
        self._isUserInstructToPresentItem = item
        self.nanoseconds = nanoseconds
        self.delay = delay
        self.fullScreenContent = fullScreenContent
        self.onAppear = onAppear
        self.onDisappear = onDisappear
        self.isActualPresented = item.wrappedValue
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: isUserInstructToPresentItem) { newItem in
                if newItem != nil {
                    if let delay {
                        Task {
                            try? await Task.sleep(nanoseconds: delay)
                            // Ignore if the request changed while waiting.
                            guard isUserInstructToPresentItem == newItem else { return }
                            setActualPresented(newItem)
                        }
                    } else {
                        setActualPresented(newItem)
                    }
                } else {
                    // Keep the cover alive while the dismiss animation runs.
                    Task {
                        try? await Task.sleep(nanoseconds: nanoseconds)
                        guard isUserInstructToPresentItem == newItem else { return }
                        setActualPresented(newItem)
                    }
                }
            }
            .fullScreenCover(item: $isActualPresented) { item in
                fullScreenContent(item)
                    .transparentPresentationBackground()
                    .onAppear {
                        enableUIViewAnimationsIfNeeded()
                        onAppear()
                    }
                    .onDisappear {
                        enableUIViewAnimationsIfNeeded()
                        onDisappear()
                    }
            }
    }

    /// Swaps the presented item without UIKit's slide-up animation.
    /// UIKit animations are disabled only for the instant of the swap and re-enabled when the cover appears/disappears.
    private func setActualPresented(_ item: Item?) {
        guard isActualPresented != item else { return }
        UIView.setAnimationsEnabled(false)
        isActualPresented = item
    }
}

private struct AnimatableFullScreenViewModifier<FullScreenContent: View>: ViewModifier {
    @Binding var isUserInstructToPresent: Bool
    @State var isActualPresented: Bool

    let nanoseconds: UInt64
    let delay: UInt64?
    let fullScreenContent: () -> (FullScreenContent)
    let onAppear: () -> Void
    let onDisappear: () -> Void

    init(
        isPresented: Binding<Bool>,
        duration nanoseconds: UInt64,
        delay: UInt64?,
        fullScreenContent: @escaping () -> FullScreenContent,
        onAppear: @escaping () -> Void,
        onDisappear: @escaping () -> Void
    ) {
        self._isUserInstructToPresent = isPresented
        self.nanoseconds = nanoseconds
        self.delay = delay
        self.fullScreenContent = fullScreenContent
        self.onAppear = onAppear
        self.onDisappear = onDisappear
        self.isActualPresented = isPresented.wrappedValue
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: isUserInstructToPresent) { newValue in
                if newValue {
                    if let delay {
                        Task {
                            try? await Task.sleep(nanoseconds: delay)
                            // Ignore if the request changed while waiting.
                            guard isUserInstructToPresent == newValue else { return }
                            setActualPresented(newValue)
                        }
                    } else {
                        setActualPresented(newValue)
                    }
                } else {
                    // Keep the cover alive while the dismiss animation runs.
                    Task {
                        try? await Task.sleep(nanoseconds: nanoseconds)
                        guard isUserInstructToPresent == newValue else { return }
                        setActualPresented(newValue)
                    }
                }
            }
            .fullScreenCover(isPresented: $isActualPresented) {
                fullScreenContent()
                    .transparentPresentationBackground()
                    .onAppear {
                        enableUIViewAnimationsIfNeeded()
                        onAppear()
                    }
                    .onDisappear {
                        enableUIViewAnimationsIfNeeded()
                        onDisappear()
                    }
            }
    }

    /// Toggles the cover without UIKit's slide-up animation.
    /// UIKit animations are disabled only for the instant of the toggle and re-enabled when the cover appears/disappears.
    private func setActualPresented(_ isPresented: Bool) {
        guard isActualPresented != isPresented else { return }
        UIView.setAnimationsEnabled(false)
        isActualPresented = isPresented
    }
}

private func enableUIViewAnimationsIfNeeded() {
    if !UIView.areAnimationsEnabled {
        UIView.setAnimationsEnabled(true)
    }
}

private extension View {
    /// Makes the fullScreenCover container transparent so only the popup's own background is visible.
    @ViewBuilder
    func transparentPresentationBackground() -> some View {
        if #available(iOS 16.4, *) {
            presentationBackground(.clear)
        } else {
            background(BackgroundTransparentView())
        }
    }
}

private struct BackgroundTransparentView: UIViewRepresentable {
    func makeUIView(context _: Context) -> UIView {
        TransparentView()
    }

    func updateUIView(_: UIView, context _: Context) {}

    private class TransparentView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            clearContainerBackground()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            clearContainerBackground()
        }

        private func clearContainerBackground() {
            superview?.superview?.backgroundColor = .clear
        }
    }
}
