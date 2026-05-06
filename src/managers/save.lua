-- Save/load 1-slot serializado em save.lua dentro do save dir do LÖVE.
-- Formato: arquivo lua que retorna a tabela. Estrutura definida em run.lua.

local M = {}

local FILE = "save.lua"

local function serialize(value, indent)
    indent = indent or ""
    local t = type(value)
    if t == "nil" then return "nil"
    elseif t == "boolean" then return tostring(value)
    elseif t == "number" then
        if value ~= value then return "0/0"            -- NaN
        elseif value == math.huge then return "math.huge"
        elseif value == -math.huge then return "-math.huge"
        end
        return tostring(value)
    elseif t == "string" then return string.format("%q", value)
    elseif t == "table" then
        local parts = { "{\n" }
        local next_indent = indent .. "  "
        local n = #value
        for i = 1, n do
            parts[#parts + 1] = next_indent .. serialize(value[i], next_indent) .. ",\n"
        end
        for k, v in pairs(value) do
            local skip = type(k) == "number" and k >= 1 and k <= n and math.floor(k) == k
            if not skip then
                local key
                if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                    key = k
                else
                    key = "[" .. serialize(k, next_indent) .. "]"
                end
                parts[#parts + 1] = next_indent .. key .. " = " .. serialize(v, next_indent) .. ",\n"
            end
        end
        parts[#parts + 1] = indent .. "}"
        return table.concat(parts)
    end
    error("cannot serialize type " .. t)
end

function M.exists()
    return love.filesystem.getInfo(FILE) ~= nil
end

-- True se há save com `run` populado (não só com language).
function M.has_run()
    local data = M.load()
    return data ~= nil and type(data.run) == "table"
end

function M.load()
    if not M.exists() then return nil end
    local content = love.filesystem.read(FILE)
    if not content then return nil end
    local chunk, err = loadstring(content, "save")
    if not chunk then
        print("[save] parse error:", err)
        return nil
    end
    local ok, data = pcall(chunk)
    if not ok or type(data) ~= "table" then
        print("[save] eval error:", data)
        return nil
    end
    return data
end

function M.save(data)
    local content = "return " .. serialize(data) .. "\n"
    local ok, err = love.filesystem.write(FILE, content)
    if not ok then print("[save] write error:", err) end
    return ok
end

function M.clear()
    if M.exists() then love.filesystem.remove(FILE) end
end

return M
