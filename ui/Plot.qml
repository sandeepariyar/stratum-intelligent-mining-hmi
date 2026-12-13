import QtQuick

Canvas {
    property var samples: []
    property real low: 0
    property real high: 100
    property color stroke: app.aqua
    property real limit: -1
    onSamplesChanged: if (visible) requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onStrokeChanged: requestPaint()
    onPaint: {
        let c = getContext("2d");
        c.reset();
        c.strokeStyle = app.line;
        c.lineWidth = 1;
        for (let i = 0; i < 5; i++) {
            let y = 1 + i * (height - 2) / 4;
            c.beginPath();
            c.moveTo(0, y);
            c.lineTo(width, y);
            c.stroke();
        }
        function ry(v) {
            return Math.max(2, Math.min(height - 2, height - ((v - low) / (high - low)) * height));
        }
        if (limit >= 0) {
            c.strokeStyle = app.amber;
            c.beginPath();
            c.moveTo(0, ry(limit));
            c.lineTo(width, ry(limit));
            c.stroke();
        }
        if (!samples || samples.length < 2)
            return;
        c.beginPath();
        for (let j = 0; j < samples.length; j++) {
            let x = j * width / (samples.length - 1);
            if (j === 0)
                c.moveTo(x, ry(samples[j]));
            else
                c.lineTo(x, ry(samples[j]));
        }
        c.strokeStyle = stroke;
        c.lineWidth = 2.7;
        c.stroke();
        c.lineTo(width, height);
        c.lineTo(0, height);
        c.closePath();
        c.globalAlpha = .099;
        c.fillStyle = stroke;
        c.fill();
    }
}
