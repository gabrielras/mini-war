-- Animacao de morte FIEL a variante 5 do exemplo/meeple/main.lua:
-- linha desce da cabeca aos pes, meeple visivel so abaixo da linha (scissor),
-- particulas brotam na linha enquanto desce e caem com gravidade.

local meeple = require("src.meeple")

local M = {}
M.list = {}

local DIS_CYCLE = 1.5            -- tempo da linha descer do topo aos pes
local TOP_OFFSET = 18            -- altura do topo da cabeca acima do pe (igual exemplo)
local PARTICLE_RATE = 70         -- particulas por segundo durante o ciclo
local GRAVITY = 200
local PARTICLE_LIFE = 1.0        -- tempo de vida de cada particula apos spawnar
local TAIL_TIME = 1.5            -- tempo extra apos ciclo pras particulas terminarem

function M.reset() M.list = {} end

function M.spawn(x, feet_y, color)
    table.insert(M.list, {
        x = x, feet_y = feet_y, color = color or { 1, 1, 1 },
        t = 0,
        particles = {},
    })
end

function M.update(dt)
    local i = 1
    while i <= #M.list do
        local d = M.list[i]
        d.t = d.t + dt
        local p = d.t / DIS_CYCLE
        local TOP = d.feet_y - TOP_OFFSET
        local dis_y = TOP + math.min(1, p) * (d.feet_y - TOP)

        -- spawn particulas na linha
        if p < 1 then
            local rate = PARTICLE_RATE * dt
            while rate > 0 do
                if math.random() < math.min(1, rate) then
                    table.insert(d.particles, {
                        x = d.x + (math.random() - 0.5) * 8,
                        y = dis_y + (math.random() - 0.5) * 1.5,
                        vx = (math.random() - 0.5) * 10,
                        vy = math.random() * 5,
                        life = 0,
                        max_life = PARTICLE_LIFE,
                        landed = false,
                    })
                end
                rate = rate - 1
            end
        end

        -- atualiza particulas
        local FLOOR_Y = d.feet_y
        local pi = 1
        while pi <= #d.particles do
            local part = d.particles[pi]
            part.life = part.life + dt
            if part.life >= part.max_life then
                table.remove(d.particles, pi)
            else
                if not part.landed then
                    part.vy = part.vy + GRAVITY * dt
                    part.x = part.x + part.vx * dt
                    part.y = part.y + part.vy * dt
                    if part.y >= FLOOR_Y then
                        part.y = FLOOR_Y
                        part.landed = true
                        part.vx = 0; part.vy = 0
                    end
                end
                pi = pi + 1
            end
        end

        -- remove a morte quando ciclo + tail acabou
        if d.t >= DIS_CYCLE + TAIL_TIME then
            table.remove(M.list, i)
        else
            i = i + 1
        end
    end
end

function M.draw()
    for _, d in ipairs(M.list) do
        local p = d.t / DIS_CYCLE
        local TOP = d.feet_y - TOP_OFFSET
        local dis_y = TOP + math.min(1, p) * (d.feet_y - TOP)

        -- meeple visivel SO ABAIXO da linha (cabeca some primeiro)
        if p < 1 then
            local screen_h = love.graphics.getHeight()
            local screen_w = love.graphics.getWidth()
            local cy = math.floor(dis_y)
            love.graphics.setScissor(0, cy, screen_w, screen_h - cy)
            local m_local = { x = d.x, y = d.feet_y, anim_t = 0, moving = false, facing = 1 }
            meeple.draw(m_local, d.color)
            love.graphics.setScissor()
        end

        -- particulas (cor do meeple morto)
        for _, part in ipairs(d.particles) do
            local t = part.life / part.max_life
            local alpha = part.landed and (1 - t) * 0.7 or 1
            love.graphics.setColor(d.color[1], d.color[2], d.color[3], alpha)
            love.graphics.rectangle("fill", part.x, part.y, 1.5, 1.5)
        end
    end
end

return M
