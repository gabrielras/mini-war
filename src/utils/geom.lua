-- Helpers de geometria pra GeoJSON polygons
local M = {}

-- Extrai polygons (rings exteriores) de uma feature GeoJSON.
-- Retorna lista de polygons; cada polygon = array plano {lon1,lat1,...}
function M.extract_polygons(feature)
    local polys = {}
    local g = feature.geometry
    if not g then return polys end
    local function add_polygon(rings)
        local outer = rings[1]
        if not outer then return end
        local flat = {}
        for _, p in ipairs(outer) do
            flat[#flat + 1] = p[1]
            flat[#flat + 1] = p[2]
        end
        if #flat >= 6 then polys[#polys + 1] = flat end
    end
    if g.type == "Polygon" then
        add_polygon(g.coordinates)
    elseif g.type == "MultiPolygon" then
        for _, poly in ipairs(g.coordinates) do add_polygon(poly) end
    end
    return polys
end

function M.bbox_of(polys)
    local minx, miny, maxx, maxy = math.huge, math.huge, -math.huge, -math.huge
    for _, poly in ipairs(polys) do
        for i = 1, #poly, 2 do
            local x, y = poly[i], poly[i + 1]
            if x < minx then minx = x end
            if x > maxx then maxx = x end
            if y < miny then miny = y end
            if y > maxy then maxy = y end
        end
    end
    return minx, miny, maxx, maxy
end

function M.poly_area(poly)
    local a, n = 0, #poly / 2
    for i = 1, n do
        local j = (i % n) + 1
        local xi, yi = poly[(i - 1) * 2 + 1], poly[(i - 1) * 2 + 2]
        local xj, yj = poly[(j - 1) * 2 + 1], poly[(j - 1) * 2 + 2]
        a = a + xi * yj - xj * yi
    end
    return math.abs(a) * 0.5
end

function M.bbox_overlap(b1, b2, padding)
    return not (b1.maxx + padding < b2.minx or
                b2.maxx + padding < b1.minx or
                b1.maxy + padding < b2.miny or
                b2.maxy + padding < b1.miny)
end

function M.are_adjacent(polys_a, polys_b, threshold)
    local t2 = threshold * threshold
    for _, pa in ipairs(polys_a) do
        for ia = 1, #pa, 2 do
            local xa, ya = pa[ia], pa[ia + 1]
            for _, pb in ipairs(polys_b) do
                for ib = 1, #pb, 2 do
                    local dx = xa - pb[ib]
                    local dy = ya - pb[ib + 1]
                    if dx * dx + dy * dy < t2 then return true end
                end
            end
        end
    end
    return false
end

-- centroide aproximado (media dos vertices) — bom o suficiente pra UI
function M.centroid_of_polys(polys)
    local sx, sy, n = 0, 0, 0
    for _, p in ipairs(polys) do
        for i = 1, #p, 2 do
            sx = sx + p[i]; sy = sy + p[i + 1]; n = n + 1
        end
    end
    if n == 0 then return 0, 0 end
    return sx / n, sy / n
end

return M
