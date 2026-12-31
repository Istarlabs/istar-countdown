// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

.pragma library

// Outlines for Lights.qml. An outline is a list of pieces, each a list of [x, y] from one corner to the next, so that a
// light sits on every corner. The effects draw in units of their own and scale the whole figure.

const Bulb = 6.2;

// Each on the dark and on the light side; all of them have at least 3:1 on Breeze's backgrounds and on KuroDesign.
const Tints = {
    warm: ["#FFF3D0", "#3A3F45"],
    green: ["#4BE38A", "#15803D"],
    red: ["#FF6B6B", "#D32F3A"],
    gold: ["#FFC93C", "#A86A00"],
    blue: ["#4CC9F0", "#0B76B0"],
    pink: ["#FF8FD0", "#C2408A"],
    violet: ["#C9A2FF", "#7446C9"],
    brown: ["#E0A36A", "#8A5A2B"]
};

// Several lists as one; QML's JavaScript has no flatMap().
function joined(lists) {
    return [].concat(...lists);
}

function lines(...points) {
    return points.slice(1).map((point, i) => [points[i], point]);
}

function closed(...points) {
    return lines(...points, points[0]);
}

function curve(from, control, to) {
    const steps = 16;

    return Array.from({
        length: steps + 1
    }, (_, i) => {
        const t = i / steps;
        const at = axis => (1 - t) * (1 - t) * from[axis] + 2 * t * (1 - t) * control[axis] + t * t * to[axis];

        return [at(0), at(1)];
    });
}

function oval(x, y, radiusX, radiusY) {
    const steps = 40;

    return [Array.from({
            length: steps + 1
        }, (_, i) => {
            const angle = Math.PI / 2 + i / steps * 2 * Math.PI;

            return [x + radiusX * Math.cos(angle), y + radiusY * Math.sin(angle)];
        })];
}

function star(x, y, outer, inner) {
    return closed(...Array.from({
        length: 10
    }, (_, i) => {
        const angle = -Math.PI / 2 + i * Math.PI / 5;
        const radius = i % 2 === 0 ? outer : inner;

        return [x + radius * Math.cos(angle), y + radius * Math.sin(angle)];
    }));
}

function mirror(pieces) {
    return pieces.map(piece => piece.map(([x, y]) => [-x, y]));
}

// The places of the lights along one piece: evenly spread, with one on each end.
function along(piece, spacing) {
    const lengths = piece.slice(1).map((point, i) => Math.hypot(point[0] - piece[i][0], point[1] - piece[i][1]));
    const total = lengths.reduce((sum, length) => sum + length, 0);
    const count = Math.max(1, Math.round(total / spacing));
    const places = [];
    let index = 0;
    let passed = 0;

    for (let i = 0; i <= count; ++i) {
        const goal = total * i / count;

        while (index < lengths.length - 1 && passed + lengths[index] < goal) {
            passed += lengths[index++];
        }

        const share = lengths[index] > 0 ? Math.min(1, (goal - passed) / lengths[index]) : 0;
        const [from, to] = [piece[index], piece[index + 1]];

        places.push([from[0] + (to[0] - from[0]) * share, from[1] + (to[1] - from[1]) * share]);
    }

    return places;
}

// The places of the lights of a whole outline; where two pieces meet there is one light, not two.
function places(pieces, spacing = Bulb * 1.75) {
    const taken = new Set();

    return joined(pieces.map(piece => along(piece, spacing))).filter(([x, y]) => {
        const key = Math.round(x / Bulb * 2) + "/" + Math.round(y / Bulb * 2);

        return taken.has(key) ? false : taken.add(key);
    });
}

// SVG path data with a point at each place: a line without length, of which only the round caps are drawn.
function dots(points) {
    return points.map(([x, y]) => `M${x.toFixed(1)} ${y.toFixed(1)}h.01`).join("");
}

function outline(pieces, spacing) {
    return dots(places(pieces, spacing));
}
