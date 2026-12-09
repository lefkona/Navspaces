import Foundation

/// Where one of the app's windows opens: on the display you're working on, not
/// where it was last closed. Pure geometry (screen points, as AppKit uses them)
/// so it can be tested.
public enum WindowPlacement {
    /// The frame for a window whose last frame was `saved`, opening on the
    /// display with frame `screen` and usable area `visible` (without menu bar
    /// and Dock). A window already on that display (its centre is) stays where
    /// it was; otherwise it keeps its size, shrunk to fit if the display is
    /// smaller, and is centred in the usable area.
    public static func frame(saved: CGRect, on screen: CGRect, visible: CGRect) -> CGRect {
        // Plain arithmetic: NavspacesCore uses Foundation only, without CGRect's CoreGraphics helpers.
        let centreX: CGFloat = saved.origin.x + saved.size.width / 2
        let centreY: CGFloat = saved.origin.y + saved.size.height / 2
        if centreX >= screen.origin.x, centreX < screen.origin.x + screen.size.width,
           centreY >= screen.origin.y, centreY < screen.origin.y + screen.size.height {
            return saved
        }
        let width = min(saved.size.width, visible.size.width)
        let height = min(saved.size.height, visible.size.height)
        let x: CGFloat = visible.origin.x + (visible.size.width - width) / 2
        let y: CGFloat = visible.origin.y + (visible.size.height - height) / 2
        return CGRect(origin: CGPoint(x: x, y: y), size: CGSize(width: width, height: height))
    }
}
