-- Indicador de tropas: disco branco no centroide do território + número
-- desenhado abaixo. Resolve colisões: tenta posicionar o texto abaixo,
-- depois acima/direita/esquerda se chocaria com outros discos ou labels.
local fontm = require("src.managers.font")

local M = {}

local FONT_SIZE = 12
local GAP = 4
local CANDIDATES = { "below", "above", "right", "left" }

local function disc_info(country, time)
    local cx = country.centroid.x
    local cy = country.centroid.y
    local r  = country:disc_radius()
    local scale = 1
    if country.selected then scale = 1 + 0.08 * math.sin(time * 6) end
    if country.flash_t > 0 then scale = scale + country.flash_t / 0.4 * 0.12 end
    return cx, cy, r * scale
end

local function candidate_rect(pos, cx, cy, r, tw, th)
    local x1, y1
    if pos == "below" then
        x1 = cx - tw / 2; y1 = cy + r + GAP
    elseif pos == "above" then
        x1 = cx - tw / 2; y1 = cy - r - th - GAP
    elseif pos == "right" then
        x1 = cx + r + GAP; y1 = cy - th / 2
    elseif pos == "left" then
        x1 = cx - r - GAP - tw; y1 = cy - th / 2
    end
    return { x1 = x1, y1 = y1, x2 = x1 + tw, y2 = y1 + th }
end

local function rects_overlap(a, b)
    return not (a.x2 < b.x1 or a.x1 > b.x2 or a.y2 < b.y1 or a.y1 > b.y2)
end

local function rect_circle_overlap(rect, cx, cy, r)
    local nx = math.max(rect.x1, math.min(cx, rect.x2))
    local ny = math.max(rect.y1, math.min(cy, rect.y2))
    local dx, dy = cx - nx, cy - ny
    return dx * dx + dy * dy <= r * r
end

function M.init() end

function M.draw_all(world, time)
    fontm.set_bold(FONT_SIZE)
    local font = fontm.get_bold(FONT_SIZE)
    local th = font:getHeight()

    -- 1) calcula disco + métricas do texto pra cada tile
    local discs = {}
    for i, c in ipairs(world.tiles) do
        local cx, cy, r = disc_info(c, time)
        local txt = tostring(c.troops)
        discs[i] = {
            cx = cx, cy = cy, r = r,
            txt = txt, tw = font:getWidth(txt), th = th,
        }
    end

    -- 2) escolhe posição do label (abaixo > acima > direita > esquerda)
    local labels = {}
    for i, d in ipairs(discs) do
        local chosen
        for _, pos in ipairs(CANDIDATES) do
            local rect = candidate_rect(pos, d.cx, d.cy, d.r, d.tw, d.th)
            local ok = true
            for j, other in ipairs(discs) do
                if i ~= j and rect_circle_overlap(rect, other.cx, other.cy, other.r) then
                    ok = false; break
                end
            end
            if ok then
                for _, placed in ipairs(labels) do
                    if rects_overlap(rect, placed) then ok = false; break end
                end
            end
            if ok then chosen = rect; break end
        end
        labels[i] = chosen or candidate_rect("below", d.cx, d.cy, d.r, d.tw, d.th)
    end

    -- 3) desenha discos
    love.graphics.setColor(1, 1, 1, 1)
    for _, d in ipairs(discs) do
        love.graphics.circle("fill", d.cx, d.cy, d.r, 64)
    end

    -- 4) desenha textos (oculta no menu)
    if not world.menu_mode then
        love.graphics.setColor(0.10, 0.10, 0.13, 1)
        for i, lbl in ipairs(labels) do
            love.graphics.print(discs[i].txt, lbl.x1, lbl.y1)
        end
    end
end

-- legado: mantém M.draw como no-op pra não quebrar callers antigos.
function M.draw(_country, _time) end

return M
