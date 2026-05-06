-- Ícones renderizados a partir de path data SVG embutido em código Lua —
-- nenhum arquivo .svg é lido em runtime; o catálogo abaixo é a fonte única.
--
-- Fonte do path data: Tabler Icons (MIT License), versão `outline` ou `filled`,
-- viewBox 24x24, stroke-width 2, stroke-linecap/linejoin "round".
-- https://github.com/tabler/tabler-icons -- Copyright (c) 2020-2024 codecalm.net
--
-- Cada entrada do CATALOG segue o mesmo formato:
--   { fill = bool, paths = {...}, paths2 = {...}?, flip_x = bool? }
-- - paths/paths2: listas de path strings ("M…L…Z…"). paths2 é renderizado
--   com a 2ª cor (color2), pra ícones bicolores como target_arrow.
-- - fill = true: cada subpath vira polygon("fill"). Os subpaths precisam ser
--   simples e fechados (terminam onde começam, ou via Z).
-- - fill = false: cada subpath vira love.graphics.line (stroke).
-- - flip_x: espelha em x (compartilha catálogo com a versão simétrica).

local svg = require("src.utils.svg_path")

local M = {}

local VIEWBOX = 24

local CATALOG = {
    chess_queen = { fill = false, paths = {
        "M16 16l2 -11l-4 4l-2 -5l-2 5l-4 -4l2 11",
        "M8 16l-1.447 .724a1 1 0 0 0 -.553 .894v2.382h12v-2.382a1 1 0 0 0 -.553 -.894l-1.447 -.724h-8",
        "M11 4a1 1 0 1 0 2 0a1 1 0 1 0 -2 0",
        "M5 5a1 1 0 1 0 2 0a1 1 0 1 0 -2 0",
        "M17 5a1 1 0 1 0 2 0a1 1 0 1 0 -2 0",
    } },

    target_arrow = { fill = false,
        paths = {
            "M11 12a1 1 0 1 0 2 0a1 1 0 1 0 -2 0",
            "M12 7a5 5 0 1 0 5 5",
            "M13 3.055a9 9 0 1 0 7.941 7.945",
        },
        paths2 = {
            "M15 6v3h3l3 -3h-3v-3l-3 3",
            "M15 9l-3 3",
        },
    },

    flame = { fill = false, paths = {
        "M12 10.941c2.333 -3.308 .167 -7.823 -1 -8.941c0 3.395 -2.235 5.299 -3.667 6.706c-1.43 1.408 -2.333 3.294 -2.333 5.588c0 3.704 3.134 6.706 7 6.706c3.866 0 7 -3.002 7 -6.706c0 -1.712 -1.232 -4.403 -2.333 -5.588c-2.084 3.353 -3.257 3.353 -4.667 2.235",
    } },

    arrow_left = { fill = false, paths = {
        "M5 12h14",
        "M5 12l6 6",
        "M5 12l6 -6",
    } },

    -- arrow_right = arrow_left espelhado horizontalmente (compartilha o path).
    arrow_right = { fill = false, flip_x = true, paths = {
        "M5 12h14",
        "M5 12l6 6",
        "M5 12l6 -6",
    } },

    clock = { fill = false, paths = {
        "M3 12a9 9 0 1 0 18 0a9 9 0 0 0 -18 0",
        "M12 7v5l3 3",
    } },

    arrow_down_left = { fill = false, paths = {
        "M17 7L7 17",
        "M16 17H7V8",
    } },

    -- arrow_down_right = arrow_down_left espelhado.
    arrow_down_right = { fill = false, flip_x = true, paths = {
        "M17 7L7 17",
        "M16 17H7V8",
    } },

    -- player-play (tabler filled): triângulo simples.
    play = { fill = true, paths = {
        "M7 4v16l13 -8z",
    } },

    -- player-pause-filled (tabler): 2 retângulos arredondados.
    pause = { fill = true, paths = {
        "M9 4H7a2 2 0 0 0 -2 2v12a2 2 0 0 0 2 2h2a2 2 0 0 0 2 -2V6a2 2 0 0 0 -2 -2",
        "M17 4h-2a2 2 0 0 0 -2 2v12a2 2 0 0 0 2 2h2a2 2 0 0 0 2 -2V6a2 2 0 0 0 -2 -2",
    } },

    -- trash-filled (tabler): silhueta da lixeira (subpaths internos viram
    -- "preenchidos" pq LÖVE não suporta even-odd rule; em tamanho pequeno o
    -- detalhe das listras some sem prejuízo visual).
    trash = { fill = true, paths = {
        "M20 6a1 1 0 0 1 .117 1.993L20 8h-.081L19 19a3 3 0 0 1 -2.824 2.995L16 22H8c-1.598 0 -2.904 -1.249 -2.992 -2.75l-.005 -.167L4.08 8H4a1 1 0 0 1 -.117 -1.993L4 6z",
        "M14 2a2 2 0 0 1 2 2a1 1 0 0 1 -1.993 .117L14 4h-4l-.007 .117A1 1 0 0 1 8 4a2 2 0 0 1 1.85 -1.995L10 2z",
    } },
}

local function setup(x, y, size, flip_x)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(size / VIEWBOX)
    if flip_x then love.graphics.scale(-1, 1) end
    love.graphics.translate(-VIEWBOX / 2, -VIEWBOX / 2)
    love.graphics.setLineStyle("smooth")
    love.graphics.setLineJoin("bevel")
    love.graphics.setLineWidth(2)
end

local function draw_paths(d_list, color, fill)
    love.graphics.setColor(color)
    for _, d in ipairs(d_list) do
        for _, pts in ipairs(svg.parse(d)) do
            if fill then
                if #pts >= 6 then love.graphics.polygon("fill", pts) end
            else
                if #pts >= 4 then love.graphics.line(pts) end
            end
        end
    end
end

function M.draw(name, x, y, size, color1, color2)
    local entry = CATALOG[name]
    if not entry then return end
    setup(x, y, size, entry.flip_x)
    draw_paths(entry.paths, color1, entry.fill)
    if entry.paths2 then
        draw_paths(entry.paths2, color2 or color1, entry.fill)
    end
    love.graphics.pop()
end

return M
