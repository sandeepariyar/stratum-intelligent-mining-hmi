import QtQuick

Canvas {
    id: g
    property int icon: 0
    property color tint: app.soft
    width: 24
    height: width
    onIconChanged: requestPaint()
    onTintChanged: requestPaint()
    onPaint: {
        let c = getContext("2d");
        c.reset();
        c.scale(width / 24, height / 24);
        c.strokeStyle = tint;
        c.fillStyle = tint;
        c.lineWidth = 1.65;
        c.lineJoin = "round";
        c.lineCap = "round";
        function line(p) {
            c.beginPath();
            c.moveTo(p[0], p[1]);
            for (let i = 2; i < p.length; i += 2)
                c.lineTo(p[i], p[i + 1]);
            c.stroke();
        }
        function ring(x, y, r) {
            c.beginPath();
            c.arc(x, y, r, 0, Math.PI * 2);
            c.stroke();
        }
        switch (icon) {
        case 0:
            line([2, 5, 22, 5, 22, 18, 2, 18, 2, 5]);
            line([7, 21, 17, 21]);
            line([6, 13, 9, 13, 11, 9, 14, 15, 16, 12, 19, 12]);
            break;
        case 1:
            ring(5, 18, 3);
            ring(19, 5, 3);
            line([5, 15, 5, 8, 7, 6, 11, 6, 13, 8, 13, 16, 15, 18, 18, 18, 19, 17, 19, 9]);
            break;
        case 2:
            ring(12, 12, 9);
            ring(12, 12, 5);
            line([12, 12, 20, 4]);
            c.fillRect(11, 11, 2, 2);
            break;
        case 3:
            line([12, 2, 21, 7, 21, 17, 12, 22, 3, 17, 3, 7, 12, 2]);
            line([3, 7, 12, 12, 21, 7]);
            line([12, 12, 12, 22]);
            break;
        case 4:
            line([1, 12, 6, 12, 9, 4, 14, 20, 17, 12, 23, 12]);
            break;
        case 5:
            line([3, 3, 3, 20, 22, 20]);
            line([7, 15, 7, 10]);
            line([12, 15, 12, 5]);
            line([17, 15, 17, 8]);
            line([22, 15, 22, 3]);
            break;
        case 6:
            ring(12, 12, 4);
            for (let i = 0; i < 8; i++) {
                let a = i * Math.PI / 4;
                line([12 + 7 * Math.cos(a), 12 + 7 * Math.sin(a), 12 + 10 * Math.cos(a), 12 + 10 * Math.sin(a)]);
            }
            break;
        case 7:
            line([3, 8, 7, 8, 9, 5, 15, 5, 17, 8, 21, 8, 21, 20, 3, 20, 3, 8]);
            ring(12, 13, 3.8);
            break;
        case 8:
            line([12, 2, 22, 21, 2, 21, 12, 2]);
            line([12, 9, 12, 14]);
            line([12, 17, 12, 17.4]);
            break;
        case 9:
            line([3, 6, 20, 6, 20, 18, 3, 18, 3, 6]);
            line([22, 10, 22, 14]);
            c.fillRect(5, 8, 10, 8);
            break;
        case 10:
            line([2, 19, 2, 17]);
            line([7, 19, 7, 13]);
            line([12, 19, 12, 9]);
            line([17, 19, 17, 5]);
            line([22, 19, 22, 2]);
            break;
        case 11:
            ring(12, 12, 8);
            line([12, 1, 12, 6]);
            line([12, 18, 12, 23]);
            line([1, 12, 6, 12]);
            line([18, 12, 23, 12]);
            break;
        case 12:
            line([5, 10, 5, 4, 11, 4]);
            line([14, 4, 20, 4, 20, 10]);
            line([20, 14, 20, 20, 14, 20]);
            line([10, 20, 5, 20, 5, 14]);
            break;
        case 13:
            line([2, 7, 10, 11, 22, 4]);
            line([2, 12, 10, 16, 22, 9]);
            line([2, 17, 10, 21, 22, 14]);
            break;
        case 14:
            line([5, 10, 2, 6, 8, 5]);
            c.beginPath();
            c.arc(12, 12, 9, -2.36, 2.52);
            c.stroke();
            break;
        case 15:
            line([5, 12, 19, 12]);
            line([12, 5, 12, 19]);
            break;
        case 16:
            line([5, 12, 19, 12]);
            break;
        case 17:
            c.beginPath();
            c.moveTo(6, 4);
            c.lineTo(19, 12);
            c.lineTo(6, 20);
            c.fill();
            break;
        case 18:
            c.fillRect(5, 5, 5, 14);
            c.fillRect(14, 5, 5, 14);
            break;
        case 19:
            c.fillRect(5, 5, 14, 14);
            break;
        case 20:
            line([5, 12, 10, 17, 20, 6]);
            break;
        case 21:
            ring(12, 12, 9);
            line([12, 7, 12, 12, 16, 14]);
            break;
        case 22:
            line([3, 5, 8, 5, 8, 10, 3, 10, 3, 5]);
            line([8, 7, 21, 7]);
            line([3, 17, 16, 17]);
            line([16, 14, 21, 14, 21, 20, 16, 20, 16, 14]);
            break;
        }
    }
}
