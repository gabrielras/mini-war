-- Catálogo de powers. Cada entrada descreve dado puro: id, nome, descrição,
-- forma de fundo e ícone (com cores). Efeitos vivem em src/powers/effects.lua.

local M = {}

M.list = {
    {
        id          = "queen",
        name        = "Rainha",
        desc        = "+3 tropas iniciais",
        shape       = "rounded_square",
        shape_color = { 0x73/255, 0xc8/255, 0x9e/255 },
        icon        = "chess_queen",
        icon_color  = { 1, 1, 1 },
    },
    {
        id          = "target",
        name        = "Tiro ao Alvo",
        desc        = "+0.1 px/s na velocidade das tropas",
        shape       = "rotated_square",
        shape_color = { 0x93/255, 0x4e/255, 0xd8/255 },
        icon        = "target_arrow",
        icon_color  = { 0xff/255, 0xfd/255, 0xfe/255 },
        icon_color2 = { 0x46/255, 0x0f/255, 0x65/255 },
    },
    {
        id          = "fire",
        name        = "Fogo",
        desc        = "+3 no cap máximo de tropas",
        shape       = "decagon_pointed",
        shape_color = { 0xff/255, 0xf2/255, 0xce/255 },
        icon        = "flame",
        icon_color  = { 0x7a/255, 0x00/255, 0x00/255 },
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
