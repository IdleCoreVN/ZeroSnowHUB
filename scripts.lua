local SERVICE   = "zerosnow"   -- lấy ở tab Hub Details
local KEY_FILE  = "panda_key.txt"

local Pelinda = loadstring(game:HttpGet("https://api.pandauth.com/lib/external/v3.lua"))()

-- Các hàm executor có thể không tồn tại trên executor yếu, nên luôn bọc an toàn
local function canFile()
    return typeof(isfile) == "function"
       and typeof(readfile) == "function"
       and typeof(writefile) == "function"
end

local function loadSavedKey()
    if not canFile() then return nil end
    local ok, exists = pcall(isfile, KEY_FILE)
    if not ok or not exists then return nil end
    local ok2, key = pcall(readfile, KEY_FILE)
    if ok2 and key and #key > 0 then
        return (key:gsub("%s+", ""))  -- bỏ khoảng trắng/xuống dòng
    end
    return nil
end

local function saveKey(key)
    if canFile() then pcall(writefile, KEY_FILE, key) end
end

local function deleteSavedKey()
    if typeof(delfile) == "function" then
        pcall(delfile, KEY_FILE)
    elseif canFile() then
        pcall(writefile, KEY_FILE, "")  -- fallback: ghi rỗng nếu không có delfile
    end
end

-- Xác thực, thử lại 3 lần nếu lỗi mạng
local function validate(key, silent)
    local result
    for _ = 1, 3 do
        result = Pelinda.Init({
            Service = SERVICE,
            Key = key,
            SilentMode = silent,
        })
        if result ~= "error!!" then break end
        task.wait(1)
    end
    return result
end

-- Bước 1: thử key đã lưu
local function trySaved()
    local key = loadSavedKey()
    if not key then return false end

    local result = validate(key, true)
    if result == "validated!!" then
        return true
    elseif result == "invalid!!" then
        deleteSavedKey()   -- key hết hạn / sai / lệch HWID -> xóa để nhập lại
    end
    -- "error!!": lỗi mạng -> KHÔNG xóa key, chỉ yêu cầu thử lại
    return false
end

-- Bước 2: dùng khi người dùng nhập key trong UI
local function submitKey(key)
    local result = validate(key, false)
    if result == "validated!!" then
        saveKey(key)       -- chỉ lưu khi key hợp lệ
        return true
    end
    return false
end

-- Luồng chính
if trySaved() then
    print("Đã đăng nhập bằng key đã lưu. Hết hạn:", __PELINDA_KEY_EXPIRES_AT__ or "vĩnh viễn")
    -- chạy script chính ở đây
else
    -- Hiện UI nhập key; khi người dùng bấm xác nhận:
    --   if submitKey(textbox.Text) then <chạy script chính> end
    -- Link lấy key:
    --   local link = Pelinda.GetKeyLink({ Service = SERVICE })
    --   pcall(function() setclipboard(link) end)
end
