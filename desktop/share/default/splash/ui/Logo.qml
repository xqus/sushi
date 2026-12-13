import QtQuick
import QtQuick.Shapes

// The sushi wordmark from logo.svg, shaded into five horizontal bands from
// the theme's accent to match the shutdown icon (omarchy-theme-set-splash-icon).
// Two thirds of the SVG's size puts its 15-unit pixels on a 10px grid (81x19),
// about the 800px width of Plymouth's logo.png.
Item {
  id: logo

  property color color

  width: 750
  height: 210

  readonly property string wordmarkPath: "M30 0h120v10h-120zM180 0h30v10h-30zM300 0h30v10h-30zM390 0h120v10h-120zM540 0h30v10h-30zM720 0h30v10h-30zM30 10h120v10h-120zM180 10h30v10h-30zM300 10h30v10h-30zM390 10h120v10h-120zM540 10h30v10h-30zM720 10h30v10h-30zM30 20h120v10h-120zM180 20h30v10h-30zM300 20h30v10h-30zM390 20h120v10h-120zM540 20h30v10h-30zM720 20h30v10h-30zM0 30h30v10h-30zM180 30h30v10h-30zM300 30h30v10h-30zM360 30h30v10h-30zM540 30h30v10h-30zM0 40h30v10h-30zM180 40h30v10h-30zM300 40h30v10h-30zM360 40h30v10h-30zM540 40h30v10h-30zM0 50h30v10h-30zM180 50h30v10h-30zM300 50h30v10h-30zM360 50h30v10h-30zM540 50h30v10h-30zM0 60h30v10h-30zM180 60h30v10h-30zM300 60h30v10h-30zM360 60h30v10h-30zM540 60h30v10h-30zM600 60h60v10h-60zM720 60h30v10h-30zM0 70h30v10h-30zM180 70h30v10h-30zM300 70h30v10h-30zM360 70h30v10h-30zM540 70h30v10h-30zM600 70h60v10h-60zM720 70h30v10h-30zM0 80h30v10h-30zM180 80h30v10h-30zM300 80h30v10h-30zM360 80h30v10h-30zM540 80h30v10h-30zM600 80h60v10h-60zM720 80h30v10h-30zM30 90h90v10h-90zM180 90h30v10h-30zM300 90h30v10h-30zM390 90h90v10h-90zM540 90h60v10h-60zM660 90h30v10h-30zM720 90h30v10h-30zM30 100h90v10h-90zM180 100h30v10h-30zM300 100h30v10h-30zM390 100h90v10h-90zM540 100h60v10h-60zM660 100h30v10h-30zM720 100h30v10h-30zM30 110h90v10h-90zM180 110h30v10h-30zM300 110h30v10h-30zM390 110h90v10h-90zM540 110h60v10h-60zM660 110h30v10h-30zM720 110h30v10h-30zM120 120h30v10h-30zM180 120h30v10h-30zM300 120h30v10h-30zM480 120h30v10h-30zM540 120h30v10h-30zM660 120h30v10h-30zM720 120h30v10h-30zM120 130h30v10h-30zM180 130h30v10h-30zM300 130h30v10h-30zM480 130h30v10h-30zM540 130h30v10h-30zM660 130h30v10h-30zM720 130h30v10h-30zM120 140h30v10h-30zM180 140h30v10h-30zM300 140h30v10h-30zM480 140h30v10h-30zM540 140h30v10h-30zM660 140h30v10h-30zM720 140h30v10h-30zM120 150h30v10h-30zM180 150h30v10h-30zM270 150h60v10h-60zM480 150h30v10h-30zM540 150h30v10h-30zM660 150h30v10h-30zM720 150h30v10h-30zM120 160h30v10h-30zM180 160h30v10h-30zM270 160h60v10h-60zM480 160h30v10h-30zM540 160h30v10h-30zM660 160h30v10h-30zM720 160h30v10h-30zM120 170h30v10h-30zM180 170h30v10h-30zM270 170h60v10h-60zM480 170h30v10h-30zM540 170h30v10h-30zM660 170h30v10h-30zM720 170h30v10h-30zM0 180h120v10h-120zM210 180h60v10h-60zM300 180h30v10h-30zM360 180h120v10h-120zM540 180h30v10h-30zM660 180h30v10h-30zM720 180h30v10h-30zM0 190h120v10h-120zM210 190h60v10h-60zM300 190h30v10h-30zM360 190h120v10h-120zM540 190h30v10h-30zM660 190h30v10h-30zM720 190h30v10h-30zM0 200h120v10h-120zM210 200h60v10h-60zM300 200h30v10h-30zM360 200h120v10h-120zM540 200h30v10h-30zM660 200h30v10h-30zM720 200h30v10h-30z"

  // Same five-step lightness and saturation curve as omarchy-theme-set-splash-icon,
  // mapped onto the wordmark's 19-row pixel grid (rows 0..4, 5..6, 7..10, 11..13, 14..18).
  readonly property var bands: {
    const h = color.hslHue < 0 ? 0 : color.hslHue
    const l = color.hslLightness
    const s = color.hslSaturation
    const mid = Math.max(0.45, Math.min(0.72, l))
    return [
      { start: 0, end: 6, color: Qt.hsla(h, s, Math.min(0.92, mid + (1 - mid) * 0.62), 1) },
      { start: 6, end: 8, color: Qt.hsla(h, s, Math.min(0.84, mid + (1 - mid) * 0.30), 1) },
      { start: 8, end: 12, color: Qt.hsla(h, s, mid, 1) },
      { start: 12, end: 16, color: Qt.hsla(h, s * 0.65, Math.max(0.28, mid * 0.66), 1) },
      { start: 16, end: 21, color: Qt.hsla(h, s * 0.50, Math.max(0.18, mid * 0.38), 1) }
    ]
  }

  Repeater {
    model: logo.bands

    Item {
      required property var modelData

      x: 0
      y: logo.height * modelData.start / 21
      width: logo.width
      height: logo.height * modelData.end / 21 - y
      clip: true

      Shape {
        y: -parent.y
        width: logo.width
        height: logo.height

        ShapePath {
          fillColor: modelData.color
          strokeColor: "transparent"
          fillRule: ShapePath.OddEvenFill
          scale: Qt.size(logo.width / 750, logo.height / 210)

          PathSvg {
            path: logo.wordmarkPath
          }
        }
      }
    }
  }
}
