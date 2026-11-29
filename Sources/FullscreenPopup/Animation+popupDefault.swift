import SwiftUI

extension Animation {
    /// The default popup animation, tuned to resemble system alert presentation.
    ///
    /// A low-bounce spring (equivalent to `.spring(duration: 0.3, bounce: 0.12)`) that
    /// settles in roughly 0.25 seconds, so it finishes well within the default 0.35 second
    /// `duration` and is never cut off when the fullscreen cover is torn down.
    /// `spring(response:dampingFraction:)` is used because it is available on iOS 14.
    @usableFromInline
    static var popupDefault: Animation {
        .spring(response: 0.3, dampingFraction: 0.88)
    }
}
