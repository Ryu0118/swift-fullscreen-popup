import SwiftUI

struct PopupItemModifier<Popup: View, Background: View, Item: Identifiable & Equatable>: ViewModifier {
    @Binding var isUserInstructToPresent: Item?
    @Binding var item: Item?
    @State var isViewAppeared: Bool = false

    var presentationAnimationTrigger: Bool {
        isUserInstructToPresent != nil ? isViewAppeared : false
    }

    /// Mirrors UIAlertController: zooms in slightly from above 1 on appear, shrinks slightly on dismiss.
    var popupScale: CGFloat {
        if presentationAnimationTrigger {
            return 1
        }
        return isUserInstructToPresent != nil ? PopupScale.appearing : PopupScale.dismissing
    }

    let animation: Animation
    let duration: UInt64
    let delay: UInt64?
    let popup: (Item) -> Popup
    let background: (Bool) -> Background

    init(
        item: Binding<Item?>,
        duration nanoseconds: UInt64,
        delay: UInt64? = nil,
        animation: Animation,
        @ViewBuilder popup: @escaping (_ item: Item) -> Popup,
        @ViewBuilder background: @escaping (_ isPresented: Bool) -> Background
    ) {

        self._isUserInstructToPresent = item
        self._item = item
        self.duration = nanoseconds
        self.delay = delay
        self.animation = animation
        self.popup = popup
        self.background = background
    }

    func body(content: Content) -> some View {
        content.animatableFullScreenCover(
            item: $isUserInstructToPresent,
            duration: duration,
            delay: delay
        ) { item in
            popup(item)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .scaleEffect(popupScale)
                .opacity(presentationAnimationTrigger ? 1 : 0)
                .background(
                    background(presentationAnimationTrigger)
                        .ignoresSafeArea()
                )
                .animation(animation, value: presentationAnimationTrigger)
        } onAppear: {
            // Start the animation on the next run loop turn so the cover's first (heavy) frame
            // is committed in its initial state first; otherwise the opening frames are dropped.
            DispatchQueue.main.async {
                isViewAppeared = isUserInstructToPresent != nil
            }
        } onDisappear: {
            // When swapping items, the old cover may disappear after the new one appears.
            isViewAppeared = isUserInstructToPresent != nil
        }
    }
}
