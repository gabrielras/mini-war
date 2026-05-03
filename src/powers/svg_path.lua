-- Renderer minimalista de SVG path data pra LÖVE2D.
-- Suporta os comandos usados pelos ícones outline do Tabler:
-- M/m, L/l, H/h, V/v, A/a (arco), C/c (Bézier cúbico), Z/z.
-- Cada subpath (começando em M) vira uma sequência de pontos pra love.graphics.line.

local M = {}

local function tokenize(d)
    local tokens = {}
    local i, n = 1, #d
    while i <= n do
        local c = d:sub(i, i)
        if c:match("[MmLlHhVvAaCcSsQqTtZz]") then
            tokens[#tokens + 1] = c
            i = i + 1
        elseif c:match("[%-%+%d%.]") then
            local seen_dot = (c == ".")
            local j = i + 1
            while j <= n do
                local cj = d:sub(j, j)
                if cj == "." and not seen_dot then
                    seen_dot = true; j = j + 1
                elseif cj:match("%d") then
                    j = j + 1
                else break end
            end
            local num = tonumber(d:sub(i, j - 1))
            if num then tokens[#tokens + 1] = num end
            i = j
        else
            i = i + 1
        end
    end
    return tokens
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function bezier_cubic(x0, y0, x1, y1, x2, y2, x3, y3, segments)
    segments = segments or 24
    local pts = {}
    for k = 1, segments do
        local t = k / segments
        local mt = 1 - t
        local b0 = mt * mt * mt
        local b1 = 3 * mt * mt * t
        local b2 = 3 * mt * t * t
        local b3 = t * t * t
        pts[#pts + 1] = b0*x0 + b1*x1 + b2*x2 + b3*x3
        pts[#pts + 1] = b0*y0 + b1*y1 + b2*y2 + b3*y3
    end
    return pts
end

-- SVG arc → pontos. Implementação direta da seção F.6 do W3C SVG 1.1.
local function arc(x1, y1, rx, ry, phi_deg, large_arc, sweep, x2, y2, segments)
    segments = segments or 32
    if rx == 0 or ry == 0 then return { x2, y2 } end
    rx, ry = math.abs(rx), math.abs(ry)
    local phi = phi_deg * math.pi / 180
    local cos_phi, sin_phi = math.cos(phi), math.sin(phi)

    local dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
    local x1p =  cos_phi * dx + sin_phi * dy
    local y1p = -sin_phi * dx + cos_phi * dy

    local lambda = (x1p*x1p)/(rx*rx) + (y1p*y1p)/(ry*ry)
    if lambda > 1 then
        local sl = math.sqrt(lambda)
        rx = rx * sl; ry = ry * sl
    end

    local sign = (large_arc == sweep) and -1 or 1
    local rxsq, rysq = rx*rx, ry*ry
    local denom = rxsq * y1p*y1p + rysq * x1p*x1p
    local sq = (rxsq*rysq - rxsq*y1p*y1p - rysq*x1p*x1p) / denom
    sq = math.max(0, sq)
    local coef = sign * math.sqrt(sq)
    local cxp = coef * ( rx * y1p) / ry
    local cyp = coef * (-ry * x1p) / rx

    local cx = cos_phi * cxp - sin_phi * cyp + (x1 + x2) / 2
    local cy = sin_phi * cxp + cos_phi * cyp + (y1 + y2) / 2

    local function ang(ux, uy, vx, vy)
        local dot = ux*vx + uy*vy
        local len = math.sqrt((ux*ux + uy*uy) * (vx*vx + vy*vy))
        local a = math.acos(clamp(dot/len, -1, 1))
        if (ux*vy - uy*vx) < 0 then a = -a end
        return a
    end

    local ux, uy = (x1p - cxp)/rx, (y1p - cyp)/ry
    local vx, vy = (-x1p - cxp)/rx, (-y1p - cyp)/ry
    local theta1 = ang(1, 0, ux, uy)
    local delta = ang(ux, uy, vx, vy)
    if sweep == 0 and delta > 0 then delta = delta - 2 * math.pi
    elseif sweep == 1 and delta < 0 then delta = delta + 2 * math.pi end

    local pts = {}
    for k = 1, segments do
        local t = k / segments
        local th = theta1 + delta * t
        local cs, sn = math.cos(th), math.sin(th)
        local x = cos_phi * rx * cs - sin_phi * ry * sn + cx
        local y = sin_phi * rx * cs + cos_phi * ry * sn + cy
        pts[#pts + 1] = x
        pts[#pts + 1] = y
    end
    return pts
end

function M.parse(d)
    local tokens = tokenize(d)
    local subpaths = {}
    local current = nil
    local cur_x, cur_y = 0, 0
    local sx, sy = 0, 0
    local i = 1
    local cmd = nil

    local function append(pts)
        for k = 1, #pts do current[#current + 1] = pts[k] end
    end

    while i <= #tokens do
        if type(tokens[i]) == "string" then
            cmd = tokens[i]; i = i + 1
        end
        local lower = cmd:lower()
        local rel = (cmd == lower)

        if lower == "m" then
            local x, y = tokens[i], tokens[i + 1]; i = i + 2
            if rel then x = cur_x + x; y = cur_y + y end
            current = { x, y }
            subpaths[#subpaths + 1] = current
            cur_x, cur_y = x, y
            sx, sy = x, y
            cmd = rel and "l" or "L"
        elseif lower == "l" then
            local x, y = tokens[i], tokens[i + 1]; i = i + 2
            if rel then x = cur_x + x; y = cur_y + y end
            current[#current + 1] = x
            current[#current + 1] = y
            cur_x, cur_y = x, y
        elseif lower == "h" then
            local x = tokens[i]; i = i + 1
            if rel then x = cur_x + x end
            current[#current + 1] = x
            current[#current + 1] = cur_y
            cur_x = x
        elseif lower == "v" then
            local y = tokens[i]; i = i + 1
            if rel then y = cur_y + y end
            current[#current + 1] = cur_x
            current[#current + 1] = y
            cur_y = y
        elseif lower == "a" then
            local rx, ry = tokens[i], tokens[i + 1]
            local rot = tokens[i + 2]
            local large, sweep = tokens[i + 3], tokens[i + 4]
            local x, y = tokens[i + 5], tokens[i + 6]
            i = i + 7
            if rel then x = cur_x + x; y = cur_y + y end
            append(arc(cur_x, cur_y, rx, ry, rot, large, sweep, x, y))
            cur_x, cur_y = x, y
        elseif lower == "c" then
            local x1, y1 = tokens[i], tokens[i + 1]
            local x2, y2 = tokens[i + 2], tokens[i + 3]
            local x, y   = tokens[i + 4], tokens[i + 5]
            i = i + 6
            if rel then
                x1 = cur_x + x1; y1 = cur_y + y1
                x2 = cur_x + x2; y2 = cur_y + y2
                x  = cur_x + x;  y  = cur_y + y
            end
            append(bezier_cubic(cur_x, cur_y, x1, y1, x2, y2, x, y))
            cur_x, cur_y = x, y
        elseif lower == "z" then
            current[#current + 1] = sx
            current[#current + 1] = sy
            cur_x, cur_y = sx, sy
        end
    end
    return subpaths
end

return M
