-- Animacao de morte FIEL a variante 2 do exemplo/meeple/main.lua (explodindo).
-- Sem linha descendo, sem scissor: so explosao de particulas radiais com gravidade.
-- Particulas voam menos longe que o exemplo (speed e gravity reduzidos).

local M = {}
M.list = {}

local LIFE = 1.4
local PARTICLES = 14
local GRAVITY = 90

function M.reset() M.list = {} end

function M.spawn(x, y, color)
    local death = { t = 0, color = color or { 1, 1, 1 }, particles = {} }
    for _ = 1, PARTICLES do
        local angle = math.random() * math.pi * 2
        local s = 12 + math.random() * 18           -- velocidade reduzida (era 25-60 no exemplo)
        table.insert(death.particles, {
            ox = (math.random() - 0.5) * 4,
            oy = -(math.random() * 8) - 2,
            x = x, y = y,
            vx = math.cos(angle) * s,
            vy = math.sin(angle) * s - 18,           -- bias pra cima moderado
            size = 1.5 + math.random(0, 1),
        })
    end
    death.cx, death.cy = x, y
    table.insert(M.list, death)
end

function M.update(dt)
    local i = 1
    while i <= #M.list do
        local d = M.list[i]
        d.t = d.t + dt
        if d.t >= LIFE then
            table.remove(M.list, i)
        else
            for _, p in ipairs(d.particles) do
                p.vy = p.vy + GRAVITY * dt
                p.x = p.x + p.vx * dt
                p.y = p.y + p.vy * dt
            end
            i = i + 1
        end
    end
end

function M.draw()
    for _, d in ipairs(M.list) do
        local alpha = 1 - d.t / LIFE
        love.graphics.setColor(d.color[1], d.color[2], d.color[3], alpha)
        for _, p in ipairs(d.particles) do
            love.graphics.rectangle("fill", p.x, p.y, p.size, p.size)
        end
    end
end

return M
