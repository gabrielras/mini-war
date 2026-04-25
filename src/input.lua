-- Drag-and-drop com multi-select.
-- Press em pais seu (>1 tropa) -> origin. Arrastar passando por outros seus -> add origins.
-- Solta em alvo -> dispara batch de cada origin (que tem troops>1) ate o alvo.

local M = {}

M.state = "idle"           -- "idle" | "dragging"
M.origins = {}             -- lista de Country
M.cursor = { x = 0, y = 0 }

local function contains(list, item)
    for _, x in ipairs(list) do if x == item then return true end end
    return false
end

local function clear_selection()
    for _, c in ipairs(M.origins) do c.selected = false end
    M.origins = {}
    M.state = "idle"
end

function M.mousepressed(world, mx, my, button)
    if button == 2 then
        -- cancela
        clear_selection()
        return
    end
    if button ~= 1 then return end
    if world.state ~= "playing" then return end

    local c = world:country_at(mx, my)
    if c and c.owner == "player" and c:can_attack() then
        clear_selection()
        M.state = "dragging"
        c.selected = true
        table.insert(M.origins, c)
        M.cursor.x, M.cursor.y = mx, my
    end
end

function M.mousemoved(world, mx, my)
    if M.state ~= "dragging" then return end
    M.cursor.x, M.cursor.y = mx, my
    local c = world:country_at(mx, my)
    if c and c.owner == "player" and c:can_attack() and not contains(M.origins, c) then
        c.selected = true
        table.insert(M.origins, c)
    end
end

function M.mousereleased(world, mx, my, button)
    if button ~= 1 or M.state ~= "dragging" then return end
    local target = world:country_at(mx, my)
    if target then
        -- nao pode atacar a si mesmo (se for o unico origin)
        for _, origin in ipairs(M.origins) do
            if origin ~= target and origin:can_attack() then
                world:spawn_batch(origin, target)
            end
        end
    end
    clear_selection()
end

function M.keypressed(key)
    if key == "escape" then clear_selection() end
end

function M.draw_drag()
    if M.state ~= "dragging" then return end
    love.graphics.setColor(1, 1, 1, 0.85)
    love.graphics.setLineWidth(3)
    love.graphics.setLineStyle("smooth")
    for _, origin in ipairs(M.origins) do
        love.graphics.line(origin.centroid.x, origin.centroid.y - 20,
                           M.cursor.x, M.cursor.y)
    end
end

return M
