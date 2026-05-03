-- Ícones renderizados via path data SVG.
--
-- Os path strings abaixo são do Tabler Icons (MIT License), versão `outline`,
-- viewBox 24x24, stroke-width 2, stroke-linecap/linejoin "round".
-- https://github.com/tabler/tabler-icons -- Copyright (c) 2020-2024 codecalm.net Paweł Kuna
-- MIT License: permite uso, modificação e distribuição com a manutenção do aviso.

local svg = require("src.powers.svg_path")

local M = {}

local VIEWBOX = 24

-- chess-queen.svg
local QUEEN = {
    "M16 16l2 -11l-4 4l-2 -5l-2 5l-4 -4l2 11",
    "M8 16l-1.447 .724a1 1 0 0 0 -.553 .894v2.382h12v-2.382a1 1 0 0 0 -.553 -.894l-1.447 -.724h-8",
    "M11 4a1 1 0 1 0 2 0a1 1 0 1 0 -2 0",
    "M5 5a1 1 0 1 0 2 0a1 1 0 1 0 -2 0",
    "M17 5a1 1 0 1 0 2 0a1 1 0 1 0 -2 0",
}

-- target-arrow.svg, separado pra permitir 2 cores: anéis vs flecha
local TARGET_RINGS = {
    "M11 12a1 1 0 1 0 2 0a1 1 0 1 0 -2 0",
    "M12 7a5 5 0 1 0 5 5",
    "M13 3.055a9 9 0 1 0 7.941 7.945",
}
local TARGET_ARROW = {
    "M15 6v3h3l3 -3h-3v-3l-3 3",
    "M15 9l-3 3",
}

-- flame.svg
local FLAME = {
    "M12 10.941c2.333 -3.308 .167 -7.823 -1 -8.941c0 3.395 -2.235 5.299 -3.667 6.706c-1.43 1.408 -2.333 3.294 -2.333 5.588c0 3.704 3.134 6.706 7 6.706c3.866 0 7 -3.002 7 -6.706c0 -1.712 -1.232 -4.403 -2.333 -5.588c-2.084 3.353 -3.257 3.353 -4.667 2.235",
}

local function draw_paths(d_list, color)
    love.graphics.setColor(color)
    for _, d in ipairs(d_list) do
        for _, pts in ipairs(svg.parse(d)) do
            if #pts >= 4 then
                love.graphics.line(pts)
            end
        end
    end
end

local function setup(x, y, size)
    love.graphics.push()
    love.graphics.translate(x - size / 2, y - size / 2)
    love.graphics.scale(size / VIEWBOX)
    love.graphics.setLineStyle("smooth")
    love.graphics.setLineJoin("bevel")
    love.graphics.setLineWidth(2)
end

function M.draw(name, x, y, size, color1, color2)
    if name == "chess_queen" then
        setup(x, y, size)
        draw_paths(QUEEN, color1)
        love.graphics.pop()
    elseif name == "target_arrow" then
        setup(x, y, size)
        draw_paths(TARGET_RINGS, color1)
        draw_paths(TARGET_ARROW, color2 or color1)
        love.graphics.pop()
    elseif name == "flame" then
        setup(x, y, size)
        draw_paths(FLAME, color1)
        love.graphics.pop()
    end
end

return M
