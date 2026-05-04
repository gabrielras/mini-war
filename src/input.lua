-- Drag-and-drop simples (1 origem, 1 alvo) estilo State.io.
-- Seta com ponta triangular em azul saturado (distinta do territorio do player).

local M = {}

M.state = "idle"           -- "idle" | "dragging"
M.origin = nil             -- 1 country (sem multi-select)
M.cursor = { x = 0, y = 0 }

local function clear_selection()
    if M.origin then M.origin.selected = false end
    M.origin = nil
    M.state = "idle"
end

function M.mousepressed(world, mx, my, button)
    if button == 2 then clear_selection(); return end
    if button ~= 1 then return end
    if world.state ~= "playing" then return end

    local c = world:tile_at(mx, my)
    if c and c.owner == "player" and c:can_attack() then
        clear_selection()
        M.state = "dragging"
        c.selected = true
        M.origin = c
        M.cursor.x, M.cursor.y = mx, my
    end
end

function M.mousemoved(_, mx, my)
    if M.state ~= "dragging" then return end
    M.cursor.x, M.cursor.y = mx, my
end

function M.mousereleased(world, mx, my, button)
    if button ~= 1 or M.state ~= "dragging" then return end
    local target = world:tile_at(mx, my)
    if target and target ~= M.origin and M.origin:can_attack() then
        world:spawn_batch(M.origin, target)
    end
    clear_selection()
end

function M.keypressed(key)
    if key == "escape" then clear_selection() end
end

function M.reset()
    clear_selection()
end

function M.draw_drag()
    if M.state ~= "dragging" or not M.origin then return end

    local ox = M.origin.centroid.x
    local oy = M.origin.centroid.y
    local cx = M.cursor.x
    local cy = M.cursor.y
    local dx = cx - ox
    local dy = cy - oy
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 4 then return end
    local ux, uy = dx / len, dy / len
    local px, py = -uy, ux         -- perpendicular

    -- ponta triangular
    local TIP_LEN = 14
    local TIP_HALF = 7
    local stub_x = cx - ux * TIP_LEN
    local stub_y = cy - uy * TIP_LEN

    local color = { 0.10, 0.35, 0.85 }    -- azul mais saturado/escuro pra contrastar com o territorio

    -- linha (do origem ate a base do triangulo)
    love.graphics.setLineStyle("smooth")
    love.graphics.setLineWidth(3)
    love.graphics.setColor(color[1], color[2], color[3], 0.95)
    love.graphics.line(ox, oy, stub_x, stub_y)

    -- triangulo na ponta
    love.graphics.polygon("fill",
        cx, cy,
        stub_x + px * TIP_HALF, stub_y + py * TIP_HALF,
        stub_x - px * TIP_HALF, stub_y - py * TIP_HALF)
end

return M
