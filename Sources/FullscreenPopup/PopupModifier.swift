import SwiftUI

struct PopupModifier<Popup: View, Background: View>: ViewModifier {
    @Binding var isUserInstructToPresent: Bool
    @State var isViewAppeared: Bool = false

    var presentationAnimationTrigger: Bool {
        isUserInstructToPresent ? isViewAppeared : false
    }

    /// Mirrors UIAlertController: zooms in slightly from above 1 on appear, shrinks slightly on dismiss.
    var popupScale: CGFloat {
        if presentationAnimationTrigger {
            return 1
        }
        return isUserInstructToPresent ? PopupScale.appearing : PopupScale.dismissing
    }

    let animation: Animation
    let duration: UInt64
    let delay: UInt64?
    let popup: (Bool) -> Popup
    let background: (Bool) -> Background

    init(
        isPresented: Binding<Bool>,
        duration nanoseconds: UInt64,
        delay: UInt64? = nil,
        animation: Animation,
        @ViewBuilder popup: @escaping (_ isPresented: Bool) -> Popup,
        @ViewBuilder background: @escaping (_ isPresented: Bool) -> Background
    ) {
        self._isUserInstructToPresent = isPresented
        self.duration = nanoseconds
        self.delay = delay
        self.animation = animation
        self.popup = popup
        self.background = background
    }

    func body(content: Content) -> some View {
        content.animatableFullScreenCover(
            isPresented: $isUserInstructToPresent,
            duration: duration,
            delay: delay
        ) {
            popup(presentationAnimationTrigger)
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
                isViewAppeared = isUserInstructToPresent
            }
        } onDisappear: {
            isViewAppeared = isUserInstructToPresent
        }
    }
}

enum PopupScale {
    /// Initial scale before the popup appears.
    static let appearing: CGFloat = 1.1
    /// Final scale while the popup is dismissed.
    static let dismissing: CGFloat = 0.95
}
