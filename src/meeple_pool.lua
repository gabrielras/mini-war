-- Pool de meeples espalhados dentro de um pais.
-- Producao usa `start_birth`: enfileira evento de "nascimento" com pai vibrando
-- por 0.6s, depois o filho aparece ao lado (~18px) com facing invertido — fiel
-- ao exemplo/meeple variante "multiplicando".
-- Inicializacao bulk e chegada de batch usam add/add_at sem animacao.

local mathu = require("src.utils.math")
local meeple = require("src.meeple")

local Pool = {}
Pool.__index = Pool

local WANDER_SPEED = 8
local IDLE_MIN, IDLE_MAX = 1.0, 3.0
local WALK_MIN, WALK_MAX = 1.5, 3.5

local BIRTH_VIBRATE_TIME = 0.6
local BIRTH_OFFSET_PX    = 18

function Pool.new(country)
    local self = setmetatable({}, Pool)
    self.country = country
    self.meeples = {}
    self.births  = {}        -- { { parent = m, t, dx, facing } }
    self._global_t = 0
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

local function point_inside(country, x, y)
    for _, poly in ipairs(country.polys_screen) do
        if mathu.point_in_polygon(x, y, poly) then return true end
    end
    return false
end

local function new_meeple_at(x, y, facing)
    return {
        x = x, y = y,
        anim_t = math.random() * 1.0,
        moving = false,
        facing = facing or (math.random() < 0.5 and -1 or 1),
        idle_phase = math.random() * math.pi * 2,
        wander_state = "idle",
        wander_t = 0.5 + math.random(),
        target_x = x, target_y = y,
    }
end

-- ADD bulk: usado em init (Country.new -> sync inicial). Sem animacao.
function Pool:add(n)
    for _ = 1, n do
        local x, y = random_pos_in_country(self.country)
        table.insert(self.meeples, new_meeple_at(x, y))
    end
end

-- ADD_AT: usado pelo combate (chegada de batch). Sem animacao.
function Pool:add_at(positions)
    for _, pos in ipairs(positions) do
        table.insert(self.meeples, new_meeple_at(pos.x, pos.y))
    end
end

-- START_BIRTH: usado pela producao. Pai vibra, depois filho nasce ao lado.
-- Se o pool estiver vazio, faz fallback pra spawn imediato no centroide.
function Pool:start_birth()
    if #self.meeples == 0 then
        local x, y = random_pos_in_country(self.country)
        table.insert(self.meeples, new_meeple_at(x, y))
        return
    end
    local parent = self.meeples[math.random(#self.meeples)]
    local dir = (math.random() < 0.5) and -1 or 1
    table.insert(self.births, {
        parent = parent,
        t = 0,
        dx = dir * BIRTH_OFFSET_PX,
        facing = -(parent.facing or 1),
    })
end

function Pool:clear()
    self.meeples = {}
    self.births = {}
end

function Pool:remove(n)
    n = math.min(n, #self.meeples)
    for _ = 1, n do
        table.remove(self.meeples)
    end
end

-- SYNC: usado por set_owner / apply_send / casos que precisam ajustar contagem
-- diretamente (sem animacao). Aqui add() e bulk-spawn random.
function Pool:sync(target_count)
    local cur = #self.meeples
    if target_count > cur then
        self:add(target_count - cur)
    elseif target_count < cur then
        self:remove(cur - target_count)
    end
end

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

local function meeple_in_pool(self, m)
    for _, mm in ipairs(self.meeples) do
        if mm == m then return true end
    end
    return false
end

function Pool:update(dt)
    self._global_t = self._global_t + dt

    -- processa births
    local i = 1
    while i <= #self.births do
        local b = self.births[i]
        b.t = b.t + dt
        if not meeple_in_pool(self, b.parent) then
            table.remove(self.births, i)
        elseif b.t >= BIRTH_VIBRATE_TIME then
            -- so concretiza se ainda ha "espaco" no cap; senao apenas descarta
            if self.country.troops < self.country.cap then
                local nx = b.parent.x + b.dx
                local ny = b.parent.y
                if not point_inside(self.country, nx, ny) then
                    nx, ny = random_pos_in_country(self.country)
                end
                table.insert(self.meeples, new_meeple_at(nx, ny, b.facing))
                self.country.troops = self.country.troops + 1
            end
            table.remove(self.births, i)
        else
            i = i + 1
        end
    end

    for _, m in ipairs(self.meeples) do
        m.idle_phase = m.idle_phase + dt
        m.wander_t = m.wander_t - dt
        if m.wander_state == "moving" then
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
            if m.wander_t <= 0 then
                start_wander(self, m)
            end
        end
    end
end

function Pool:draw(body_color)
    -- shake horizontal por meeple-pai de birth ativo
    local shake_by = nil
    if #self.births > 0 then
        shake_by = {}
        for _, b in ipairs(self.births) do
            local p = b.t / BIRTH_VIBRATE_TIME
            local intensity = p * 4
            local sh = math.sin(self._global_t * 60) * intensity
            shake_by[b.parent] = (shake_by[b.parent] or 0) + sh
        end
    end

    table.sort(self.meeples, function(a, b) return a.y < b.y end)
    for _, m in ipairs(self.meeples) do
        local oy = math.sin(m.idle_phase * 1.5) * 0.6
        local original_x = m.x
        local original_y = m.y
        if shake_by and shake_by[m] then
            m.x = original_x + shake_by[m]
        end
        m.y = original_y + oy
        meeple.draw(m, body_color)
        m.x = original_x
        m.y = original_y
    end
end

return Pool
