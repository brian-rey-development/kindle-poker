local boxes = {}

function boxes.overlaps(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

function boxes.inside(box, outer)
    return box.x >= outer.x and box.y >= outer.y and box.x + box.w <= outer.x + outer.w
        and box.y + box.h <= outer.y + outer.h
end

function boxes.screen(width, height)
    return { x = 0, y = 0, w = width, h = height }
end

return boxes
