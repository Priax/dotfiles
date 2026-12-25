const step = 20;

function distance(target, at) {
    return Math.abs(target.at - at);
}

function nearest(targets, at) {
    return targets.reduce((best, target) => (distance(target, at) < distance(best, at) ? target : best));
}

function guidesAt(targets, at) {
    return targets.filter((target) => distance(target, at) < 1);
}

export function snapStart(start, length, total, margin, neighbors) {
    const targets = [
        { at: margin },
        { at: (total - length) / 2, center: true },
        { at: total - margin - length },
        ...neighbors.map((neighbor) => ({ at: neighbor.start, edge: neighbor.start, neighbor })),
        ...neighbors.map((neighbor) => ({ at: neighbor.end - length, edge: neighbor.end, neighbor })),
    ];

    const target = nearest(targets, start);
    const snapped = distance(target, start) < step / 2 ? target.at : Math.round(start / step) * step;
    const at = Math.round(Math.max(0, Math.min(snapped, total - length)));

    return { start: at, length, guides: guidesAt(targets, at) };
}

function snapEdge(edge, minimum, maximum, total, margin, neighbors) {
    const cell = step * 2;
    const targets = [
        { at: margin },
        { at: total - margin },
        ...neighbors.map((neighbor) => ({ at: neighbor.start, edge: neighbor.start, neighbor })),
        ...neighbors.map((neighbor) => ({ at: neighbor.end, edge: neighbor.end, neighbor })),
    ];
    const lines = [];

    for (let line = margin % cell; line <= total; line += cell) {
        lines.push({ at: line });
    }

    const isAllowed = (target) => target.at >= minimum && target.at <= maximum;
    const close = targets.filter((target) => isAllowed(target) && distance(target, edge) < step / 2);
    const candidates = close.length > 0 ? close : lines.filter(isAllowed);
    const at = candidates.length > 0 ? nearest(candidates, edge).at : Math.max(minimum, Math.min(edge, maximum));

    return { at, guides: guidesAt(targets, at) };
}

export function snapResize(side, start, length, minimumLength, moved, total, margin, neighbors) {
    const end = start + length;

    if (side > 0) {
        const edge = snapEdge(end + moved, start + minimumLength, total, total, margin, neighbors);
        return { start, length: edge.at - start, guides: edge.guides };
    }

    if (side < 0) {
        const edge = snapEdge(start + moved, 0, end - minimumLength, total, margin, neighbors);
        return { start: edge.at, length: end - edge.at, guides: edge.guides };
    }

    return { start, length, guides: [] };
}
