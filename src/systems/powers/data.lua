-- Catálogo de powers. Cada entrada descreve dado puro: id, nome, descrição,
-- forma de fundo e ícone (com cores). Efeitos vivem em src/powers/effects.lua.
-- Cores unificadas: shape em #303236 (cinza escuro), ícone branco.

local M = {}

local POWER_BG = { 0x48 / 255, 0x47 / 255, 0x50 / 255 }
local ICON_FG  = { 1, 1, 1 }

M.list = {
    {
        id          = "queen",
        name        = "Rainha",
        desc        = "+3 tropas iniciais",
        shape       = "circle",
        shape_color = POWER_BG,
        icon        = "chess_queen",
        icon_color  = ICON_FG,
    },
    {
        id          = "target",
        name        = "Tiro ao Alvo",
        desc        = "+0.1 px/s na velocidade das tropas",
        shape       = "rotated_square",
        shape_color = POWER_BG,
        icon        = "target_arrow",
        icon_color  = ICON_FG,
        icon_color2 = ICON_FG,
    },
    {
        id          = "fire",
        name        = "Fogo",
        desc        = "+3 no cap máximo de tropas",
        shape       = "circle",
        shape_color = POWER_BG,
        icon        = "flame",
        icon_color  = ICON_FG,
    },
}

function M.by_id(id)
    for _, p in ipairs(M.list) do
        if p.id == id then return p end
    end
    return nil
end

function M.all_ids()
    local out = {}
    for _, p in ipairs(M.list) do out[#out + 1] = p.id end
    return out
end

return M
