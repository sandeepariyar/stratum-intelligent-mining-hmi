import QtQuick

Canvas {
    id: map
    property bool large: false
    property var snapshot: d
    property color road: app.light ? "#9dadb4" : "#485b6a"
    onSnapshotChanged: if (visible)
        requestPaint()
    onVisibleChanged: if (visible)
        requestPaint()
    onRoadChanged: requestPaint()
    function mapX(x) {
        return width * (.5 + x / 174);
    }
    function mapZ(z) {
        return height * (large ? .448 : .42) + z * (height / (large ? 88 : 82));
    }
    MouseArea {
        anchors.fill: parent
        enabled: map.large
        onClicked: e => {
            for (let k of [0, 4, 7]) {
                let p = app.chartMap.nodes[k];
                if (Math.abs(map.mapX(p[0]) - e.x) < 79 && Math.abs(map.mapZ(p[1]) - e.y) < 40)
                    io.cmd("dest", k);
            }
        }
    }
    onPaint: {
        let c = getContext("2d");
        c.reset();
        let l = app.chartMap, edges = l.edges, n = l.nodes, a = large ? 1.54 : 1;
        c.fillStyle = app.light ? "#e1eaef" : "#101820";
        c.fillRect(0, 0, width, height);
        c.lineWidth = 1;
        c.strokeStyle = app.light ? "#d0dce2" : "#1d2b35";
        for (let x = 0; x < width; x += 26 * a) {
            c.beginPath();
            c.moveTo(x, 0);
            c.lineTo(x, height);
            c.stroke();
        }
        for (let y = 0; y < height; y += 26 * a) {
            c.beginPath();
            c.moveTo(0, y);
            c.lineTo(width, y);
            c.stroke();
        }
        function path(P, color, w) {
            c.strokeStyle = color;
            c.lineWidth = w;
            c.beginPath();
            for (let i = 0; i < P.length; i++) {
                if (i === 0)
                    c.moveTo(mapX(P[i][0]), mapZ(P[i][1]));
                else
                    c.lineTo(mapX(P[i][0]), mapZ(P[i][1]));
            }
            c.stroke();
        }
        function dot(x, y, r, col) {
            c.beginPath();
            c.arc(x, y, r, 0, 6.284);
            c.fillStyle = col;
            c.fill();
        }
        function label(s, x, y, t, sz) {
            c.fillStyle = t;
            c.font = "bold " + Math.round(sz * a) + "px sans-serif";
            c.textAlign = "center";
            c.fillText(s, x, y);
        }
        c.lineCap = "round";
        c.lineJoin = "round";
        if (large)
            for (let loop of l.walls)
                path(loop, road, 1.3);
        for (let e of edges)
            path(e.path, road, 9 * a);
        for (let e of edges)
            path(e.path, app.panel, 3 * a);
        path(edges[8].path, app.amber, 2.5 * a);
        for (let k of d.route)
            path(edges[k].path, app.aqua, 3.8 * a);
        if (d.edge >= 0) {
            let e = edges[d.edge], P = e.path.filter(v => d.end === e.b ? v[0] >= m.x : v[0] <= m.x);
            if (P.length)
                path(P, app.aqua, 3.8 * a);
        }
        for (let i = 0; i < n.length; i++) {
            let x = mapX(n[i][0]), y = mapZ(n[i][1]);
            dot(x, y, 5 * a, app.panel);
            dot(x, y, 3 * a, road);
            if (i === 4 || i === 7 || i === 0) {
                let active = i === d.target;
                dot(x, y, 8 * a, active ? app.aqua : app.soft);
                dot(x, y, 4.2 * a, app.bg);
                label(i === 4 ? "L04" : i === 7 ? "D02" : "BAY", x, y + (i === 7 ? 24 : -17) * a, active ? app.aqua : app.ink, 14);
            } else if (large && i !== 8)
                label("J" + i, x, y - 18 * a, app.soft, 11);
        }
        label("RESTRICTED", mapX(31), mapZ(-21) - 11 * a, app.amber, 11);
        if (large)
            label("C6", mapX(7) + 23, mapZ(11) - 18, app.soft, 11);
        if (d.fault & 8) {
            let x = mapX(8), y = mapZ(11.5);
            dot(x, y, 10 * a, app.red);
            label("×", x, y + 5 * a, "white", 16);
        }
        let x = mapX(m.x), y = mapZ(m.z);
        c.save();
        c.translate(x, y);
        c.rotate(m.heading * Math.PI / 180 + (d.reverse ? Math.PI : 0));
        dot(0, 0, 14 * a, app.selected);
        c.beginPath();
        c.moveTo(12 * a, 0);
        c.lineTo(-8 * a, -8 * a);
        c.lineTo(-5 * a, 0);
        c.lineTo(-8 * a, 8 * a);
        c.closePath();
        c.fillStyle = d.stale ? app.red : app.ink;
        c.fill();
        c.restore();
    }
}
