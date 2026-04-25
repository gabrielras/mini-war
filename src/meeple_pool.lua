-- Pool de meeples espalhados dentro de um pais.
-- Add: clona um meeple existente aleatorio (reproducao por divisao). Se nao tem
-- ninguem, spawn em posicao random dentro do poligono.
-- Update: cada meeple alterna entre wandering (anda devagar pra ponto aleatorio
-- dentro do pais) e idle (parado).

local mathu = require("src.utils.math")
local meeple = require("src.meeple")

local Pool = {}
Pool.__index = Pool

local WANDER_SPEED = 8                  -- px/s, bem devagar
local IDLE_MIN, IDLE_MAX = 1.0, 3.0     -- segundos parado
local WALK_MIN, WALK_MAX = 1.5, 3.5     -- segundos em wander max

function Pool.new(country)
    local self = setmetatable({}, Pool)
    self.country = country
    self.meeples = {}
    return self
end

function Pool.random_pos_in_country(country)
    local bb = country.bbox_screen
    if not bb then return country.centroid.x, country.centroid.y end
    for _ = 1, 30 do
        local x = bb.minx + math.random() * (bb.maxx - bb.minx)
        local y = bb.miny + math.random() * (bb.maxy - bb.miny)
        for _, poly in ipairs(country.polys_screen) do
            if mathu.point_in_polygon(x, y, poly) then
                return x, y
            end
        end
    end
    return country.centroid.x, country.centroid.y
end
local random_pos_in_country = Pool.random_pos_in_country

local function new_meeple_at(x, y, facing)
    return {
        x = x, y = y,
        anim_t = math.random() * 1.0,
        moving = false,
        facing = facing or (math.random() < 0.5 and -1 or 1),
        idle_phase = math.random() * math.pi * 2,
        wander_state = "idle",
        wander_t = 0.5 + math.random(),         -- comeca cedo no primeiro tick
        target_x = x, target_y = y,
    }
end

-- ADD: se for o primeiro batch grande (pool vazio + n>1), todos spawn random
-- (caso de inicializacao do pais). Senao clona um meeple existente aleatorio
-- (caso de reproducao por divisao).
function Pool:add(n)
    local was_empty_and_bulk = (#self.meeples == 0 and n > 1)
    for _ = 1, n do
        if was_empty_and_bulk or #self.meeples == 0 then
            local x, y = random_pos_in_country(self.country)
            table.insert(self.meeples, new_meeple_at(x, y))
        else
            local source = self.meeples[math.random(#self.meeples)]
            table.insert(self.meeples, new_meeple_at(source.x, source.y, source.facing))
        end
    end
end

-- ADD_AT: adiciona meeples em posicoes especificas (usado por combat ao receber batch)
function Pool:add_at(positions)
    for _, pos in ipairs(positions) do
        table.insert(self.meeples, new_meeple_at(pos.x, pos.y))
    end
end

function Pool:clear()
    self.meeples = {}
end

function Pool:remove(n)
    n = math.min(n, #self.meeples)
    for _ = 1, n do
        table.remove(self.meeples)
    end
end

function Pool:sync(target_count)
    local cur = #self.meeples
    if target_count > cur then
        self:add(target_count - cur)
    elseif target_count < cur then
        self:remove(cur - target_count)
    end
end

-- escolhe novo destino dentro do pais e seta meeple pra wander ate la
local function start_wander(self, m)
    local nx, ny = random_pos_in_country(self.country)
    m.target_x = nx
    m.target_y = ny
    m.wander_state = "moving"
    m.moving = true
    m.facing = (nx > m.x) and 1 or -1
    m.wander_t = WALK_MIN + math.random() * (WALK_MAX - WALK_MIN)
end

local function start_idle(m)
    m.wander_state = "idle"
    m.moving = false
    m.wander_t = IDLE_MIN + math.random() * (IDLE_MAX - IDLE_MIN)
end

function Pool:update(dt)
    for _, m in ipairs(self.meeples) do
        m.idle_phase = m.idle_phase + dt

        m.wander_t = m.wander_t - dt
        if m.wander_state == "moving" then
            -- mover em direcao ao target
            local dx = m.target_x - m.x
            local dy = m.target_y - m.y
            local d = math.sqrt(dx * dx + dy * dy)
            if d <= 1 or m.wander_t <= 0 then
                start_idle(m)
            else
                local k = math.min(WANDER_SPEED * dt / d, 1)
                m.x = m.x + dx * k
                m.y = m.y + dy * k
                m.anim_t = (m.anim_t or 0) + dt
            end
        else
            -- idle: aguardar ate timer chegar a 0, ai inicia novo wander
            if m.wander_t <= 0 then
                start_wander(self, m)
            end
        end
    end
end

function Pool:draw(body_color)
    table.sort(self.meeples, function(a, b) return a.y < b.y end)
    for _, m in ipairs(self.meeples) do
        local oy = math.sin(m.idle_phase * 1.5) * 0.6
        local original_y = m.y
        m.y = original_y + oy
        meeple.draw(m, body_color)
        m.y = original_y
    end
end

return Pool
