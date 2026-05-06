-- i18n: traduções por idioma. Carrega lazy os arquivos de assets/locales/.
-- Uso: i18n.t("menu.play"). Chave nested separada por ponto. Fallback: PT-BR.
-- Locale persistido externamente (save/settings); aqui só é estado em memória.

local M = {}

local DEFAULT_LOCALE = "pt-br"
local AVAILABLE = { "pt-br", "en" }

local current = DEFAULT_LOCALE
local tables = {}    -- { [locale] = { menu = {...}, ... } }

local function load_locale(locale)
    if tables[locale] then return tables[locale] end
    local ok, mod = pcall(require, "assets.locales." .. locale:gsub("-", "_"))
    if ok and type(mod) == "table" then
        tables[locale] = mod
        return mod
    end
    return nil
end

local function lookup(tbl, key)
    if not tbl then return nil end
    local cursor = tbl
    for part in string.gmatch(key, "[^.]+") do
        if type(cursor) ~= "table" then return nil end
        cursor = cursor[part]
    end
    return cursor
end

function M.set_locale(locale)
    if not load_locale(locale) then return false end
    current = locale
    return true
end

function M.get_locale()
    return current
end

function M.available()
    return AVAILABLE
end

-- t("menu.play"): retorna tradução. Fallback: PT-BR. Se nada bater, retorna a key.
function M.t(key)
    local val = lookup(load_locale(current), key)
    if type(val) == "string" then return val end
    if current ~= DEFAULT_LOCALE then
        val = lookup(load_locale(DEFAULT_LOCALE), key)
        if type(val) == "string" then return val end
    end
    return key
end

return M
