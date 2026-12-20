// A picture with rounded corners (or a circle), drawn on a Canvas: no shader effects,
// so it shows on every graphics chip. The picture is cropped to fill, like PreserveAspectCrop.
import QtQuick

Canvas {
    id: ri
    property url source: ""
    property real radius: 12              // width / 2 for a circle
    readonly property bool ready: _loaded !== ""
    property string _loaded: ""
    onSourceChanged: { _loaded = ""; if (source.toString() !== "") loadImage(source); requestPaint() }
    onImageLoaded: { if (isImageLoaded(source)) _loaded = source.toString(); requestPaint() }
    onWidthChanged: requestPaint(); onHeightChanged: requestPaint(); onRadiusChanged: requestPaint()
    onPaint: {
        const g = getContext("2d")
        g.reset()
        if (!ready || !isImageLoaded(source)) return
        const img = g.createImageData(source)
        const iw = img.width || width, ih = img.height || height
        const k = Math.max(width / iw, height / ih)
        const dw = iw * k, dh = ih * k
        const r = Math.min(radius, width / 2, height / 2)
        g.beginPath()
        g.moveTo(r, 0); g.lineTo(width - r, 0); g.arcTo(width, 0, width, r, r)
        g.lineTo(width, height - r); g.arcTo(width, height, width - r, height, r)
        g.lineTo(r, height); g.arcTo(0, height, 0, height - r, r)
        g.lineTo(0, r); g.arcTo(0, 0, r, 0, r)
        g.closePath()
        g.clip()
        g.drawImage(source, (width - dw) / 2, (height - dh) / 2, dw, dh)
    }
}
