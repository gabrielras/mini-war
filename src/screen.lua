-- Dimensoes centralizadas: janela e area util do mapa (com folga).

local W, H = 1280, 720
local MARGIN_X = 40
local MARGIN_Y = 50

return {
    W     = W,
    H     = H,
    MAP_W = W - MARGIN_X * 2,
    MAP_H = H - MARGIN_Y * 2,
}
