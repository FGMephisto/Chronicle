--
-- FGU Mock Environment for Standalone Lua Testing
-- Simulates core Fantasy Grounds Unity APIs (DB, StringManager, Debug, Comm, Session, etc.)
--

-- Global Mock Container
FGUMock = {}

-- -------------------------------------------------------------
-- Session & User Mocks
-- -------------------------------------------------------------
Session = {
    IsHost = true,
    UserName = "GM"
}

User = {
    isHost = function() return Session.IsHost end,
    getUsername = function() return Session.UserName end
}

-- -------------------------------------------------------------
-- Debug Mocks
-- -------------------------------------------------------------
Debug = {
    console = function(...)
        if FGUMock.verbose then
            print("[Debug.console]", ...)
        end
    end,
    chat = function(...)
        if FGUMock.verbose then
            print("[Debug.chat]", ...)
        end
    end
}

-- -------------------------------------------------------------
-- StringManager Mock
-- -------------------------------------------------------------
StringManager = {
    capitalize = function(s)
        if not s or s == "" then return "" end
        return s:sub(1,1):upper() .. s:sub(2)
    end,
    capitalizeAll = function(s)
        if not s or s == "" then return "" end
        return (s:gsub("(%a)([%w_']*)", function(first, rest) return first:upper() .. rest end))
    end,
    titleCase = function(s)
        if not s or s == "" then return "" end
        return (s:gsub("(%a)([%w_']*)", function(first, rest) return first:upper() .. rest:lower() end))
    end,
    simplify = function(s)
        if not s then return "" end
        return s:gsub("[%(%)%.%+%-%*%?,:''/-]", ""):gsub("%s", ""):lower()
    end,
    trim = function(s)
        if not s then return "" end
        return (s:gsub("^%s*(.-)%s*$", "%1"))
    end,
    strip = function(s, sChars)
        if not s then return "" end
        local pattern = "[" .. (sChars or "%s") .. "]"
        return (s:gsub(pattern, ""))
    end,
    append = function(s, vAppend, sSeparator)
        if not vAppend or vAppend == "" then return s or "" end
        if not s or s == "" then return tostring(vAppend) end
        return s .. (sSeparator or " ") .. tostring(vAppend)
    end,
    split = function(s, sDelimiter, bPreserveEmpty)
        local t = {}
        if not s then return t end
        local pattern = string.format("([^%s]+)", sDelimiter or ",")
        for match in s:gmatch(pattern) do
            table.insert(t, match)
        end
        return t
    end,
    splitByPattern = function(s, sPattern, bTrim)
        local t = {}
        if not s then return t end
        local pattern = string.format("([^%s]+)", sPattern or ",")
        for match in s:gmatch(pattern) do
            if bTrim then
                match = (match:gsub("^%s*(.-)%s*$", "%1"))
            end
            table.insert(t, match)
        end
        return t
    end,
    contains = function(t, val)
        if not t then return false end
        for _, v in pairs(t) do
            if v == val then return true end
        end
        return false
    end,
    isWord = function(sWord, vTarget)
        if type(sWord) ~= "string" then return false end
        local sLower = sWord:lower()
        if type(vTarget) == "string" then return sLower == vTarget:lower() end
        if type(vTarget) == "table" then
            for _, v in ipairs(vTarget) do
                if sLower == tostring(v):lower() then return true end
            end
        end
        return false
    end,
    ordinalize = function(n)
        local nNum = tonumber(n) or 0
        local nMod100 = nNum % 100
        if nMod100 >= 11 and nMod100 <= 13 then
            return tostring(nNum) .. "th"
        end
        local nMod10 = nNum % 10
        if nMod10 == 1 then return tostring(nNum) .. "st" end
        if nMod10 == 2 then return tostring(nNum) .. "nd" end
        if nMod10 == 3 then return tostring(nNum) .. "rd" end
        return tostring(nNum) .. "th"
    end,
    convertDiceToString = function(aDice, nMod)
        local tCounts = {}
        local tOrder = {}
        for _, d in ipairs(aDice or {}) do
            if not tCounts[d] then
                tCounts[d] = 0
                table.insert(tOrder, d)
            end
            tCounts[d] = tCounts[d] + 1
        end
        local tParts = {}
        for _, d in ipairs(tOrder) do
            table.insert(tParts, tostring(tCounts[d]) .. d)
        end
        local s = table.concat(tParts, "+")
        local n = tonumber(nMod) or 0
        if n ~= 0 then
            if s == "" then s = tostring(n)
            elseif n > 0 then s = s .. "+" .. tostring(n)
            else s = s .. tostring(n) end
        end
        return s
    end
}

-- -------------------------------------------------------------
-- In-Memory DB Node Implementation
-- -------------------------------------------------------------
local Node = {}
Node.__index = Node

function Node.new(name, path, parent)
    local self = setmetatable({}, Node)
    self._name = name or "root"
    self._path = path or ""
    self._parent = parent
    self._value = nil
    self._type = nil
    self._children = {}
    self.getName = function() return self._name end
    self.getPath = function() return self._path end
    return self
end

function Node:getName()
    return self._name
end

function Node:getNodeName()
    return self._name
end

function Node:getPath()
    return self._path
end

function Node:getValue()
    return self._value
end

function Node:setValue(v)
    self._value = v
end

function Node:getType()
    return self._type or "node"
end

function Node:getChild(sChildName)
    if not sChildName or sChildName == "" then return self end
    local curr = self
    local sRest = sChildName
    local sDots = sRest:match("^(%.%.+)")
    if sDots then
        for _ = 2, #sDots do
            if not curr._parent then return nil end
            curr = curr._parent
        end
        sRest = sRest:sub(#sDots + 1)
    end
    for part in sRest:gmatch("[^%.]+") do
        if not curr._children then return nil end
        curr = curr._children[part]
        if not curr then return nil end
    end
    return curr
end

function Node:getChildren()
    return self._children or {}
end

function Node:getChildList(sChildPath)
    local target = self
    if sChildPath and sChildPath ~= "" then
        target = self:getChild(sChildPath)
    end
    if not target or not target._children then return {} end
    local list = {}
    for _, child in pairs(target._children) do
        table.insert(list, child)
    end
    table.sort(list, function(a, b) return (a._name or "") < (b._name or "") end)
    return list
end

function Node:getChildCount(sChildPath)
    local list = self:getChildList(sChildPath)
    return #list
end

local _autoIdCounter = 0
function Node:createChild(sChildName, sType)
    if not sChildName or sChildName == "" then
        _autoIdCounter = _autoIdCounter + 1
        sChildName = string.format("id-%05d", _autoIdCounter)
    end
    -- Support dotted paths e.g. "hitlocations.main.tablerows"
    if sChildName:find("%.") then
        local curr = self
        local parts = {}
        for part in sChildName:gmatch("[^%.]+") do
            table.insert(parts, part)
        end
        for i, part in ipairs(parts) do
            local childType = (i == #parts) and sType or "node"
            curr = curr:createChild(part, childType)
        end
        return curr
    end

    if not self._children[sChildName] then
        local childPath = self._path == "" and sChildName or (self._path .. "." .. sChildName)
        local child = Node.new(sChildName, childPath, self)
        child._type = sType or "node"
        self._children[sChildName] = child
    end
    return self._children[sChildName]
end

function Node:delete()
    if self._parent then
        self._parent._children[self._name] = nil
    end
end

-- -------------------------------------------------------------
-- DB Mock API
-- -------------------------------------------------------------
DB = {
    _root = Node.new("root", ""),

    getRoot = function()
        return DB._root
    end,

    reset = function()
        DB._root = Node.new("root", "")
    end,

    findNode = function(sPath)
        if not sPath or sPath == "" then return DB._root end
        local curr = DB._root
        for part in sPath:gmatch("[^%.]+") do
            curr = curr:getChild(part)
            if not curr then return nil end
        end
        return curr
    end,

    createNode = function(sPath)
        if not sPath or sPath == "" then return DB._root end
        local curr = DB._root
        local currentPath = ""
        for part in sPath:gmatch("[^%.]+") do
            currentPath = currentPath == "" and part or (currentPath .. "." .. part)
            local child = curr:getChild(part)
            if not child then
                child = curr:createChild(part)
            end
            curr = child
        end
        return curr
    end,

    createChild = function(node, sChildName, sType)
        if not node then return nil end
        return node:createChild(sChildName, sType)
    end,

    getPath = function(node)
        if not node then return "" end
        if type(node) == "string" then return node end
        if type(node) == "table" then
            if node._path then return node._path end
            if node.getPath then return node:getPath() end
        end
        return ""
    end,

    getName = function(node)
        if not node then return "" end
        if type(node) == "string" then
            return node:match("([^%.]+)$") or node
        end
        if type(node) == "table" then
            if node._name then return node._name end
            if node.getName then return node:getName() end
        end
        return ""
    end,

    getParent = function(node)
        if not node or type(node) ~= "table" then return nil end
        return node._parent
    end,

    getChild = function(node, sChildName)
        if not node or not sChildName then return nil end
        return node:getChild(sChildName)
    end,

    getChildren = function(node, sChildName)
        if not node then return {} end
        if sChildName then
            local target = DB.getChild(node, sChildName)
            if target then return target:getChildren() else return {} end
        end
        return node:getChildren()
    end,

    getChildList = function(nodeOrPath, sChildPath)
        local target = nodeOrPath
        if type(nodeOrPath) == "string" then
            target = DB.findNode(nodeOrPath)
        end
        if not target then return {} end
        return target:getChildList(sChildPath)
    end,

    getChildCount = function(nodeOrPath, sChildPath)
        local target = nodeOrPath
        if type(nodeOrPath) == "string" then
            target = DB.findNode(nodeOrPath)
        end
        if not target then return 0 end
        return target:getChildCount(sChildPath)
    end,

    getValue = function(nodeOrPath, sChildName, vDefault)
        if not nodeOrPath then return vDefault end
        if type(nodeOrPath) == "string" then
            local node = DB.findNode(nodeOrPath)
            if not node or node:getValue() == nil then
                return sChildName -- When called as DB.getValue(sPath, vDefault)
            end
            return node:getValue()
        end
        local target = nodeOrPath
        if sChildName and sChildName ~= "" then
            target = DB.getChild(nodeOrPath, sChildName)
        end
        if not target or target:getValue() == nil then
            return vDefault
        end
        return target:getValue()
    end,

    getText = function(nodeOrPath, sChildName, sDefault)
        local v = DB.getValue(nodeOrPath, sChildName, sDefault or "")
        return v and tostring(v) or (sDefault or "")
    end,

    setValue = function(nodeOrPath, sChildOrType, sTypeOrVal, vVal)
        if not nodeOrPath then return end
        if type(nodeOrPath) == "string" then
            -- Overload: DB.setValue(sPath, sType, vVal)
            local node = DB.createNode(nodeOrPath)
            node._type = sChildOrType
            node:setValue(sTypeOrVal)
            return
        end
        -- Overload: DB.setValue(node, sChildName, sType, vVal)
        local target = nodeOrPath
        if sChildOrType and sChildOrType ~= "" then
            target = DB.getChild(nodeOrPath, sChildOrType)
            if not target then
                target = nodeOrPath:createChild(sChildOrType, sTypeOrVal)
            end
        end
        target._type = sTypeOrVal
        target:setValue(vVal)
    end,

    addHandler = function(sPath, sEvent, fnCallback)
        if FGUMock.verbose then
            print("[DB.addHandler]", sPath, sEvent)
        end
    end,

    removeHandler = function(sPath, sEvent, fnCallback)
        if FGUMock.verbose then
            print("[DB.removeHandler]", sPath, sEvent)
        end
    end,

    deleteChildren = function(nodeOrPath)
        local target = nodeOrPath
        if type(nodeOrPath) == "string" then
            target = DB.findNode(nodeOrPath)
        end
        if target and target._children then
            target._children = {}
        end
    end,

    deleteNode = function(nodeOrPath)
        if type(nodeOrPath) == "string" then
            local node = DB.findNode(nodeOrPath)
            if node then node:delete() end
        elseif type(nodeOrPath) == "table" and nodeOrPath.delete then
            nodeOrPath:delete()
        end
    end,

    deleteChild = function(nodeParent, sChildName)
        local child = DB.getChild(nodeParent, sChildName)
        if child then
            DB.deleteNode(child)
        end
    end,

    copyNode = function(nodeSrc, nodeDst)
        if not nodeSrc or not nodeDst then return false end
        nodeDst._type = nodeSrc._type
        if type(nodeSrc._value) == "table" then
            local tCopy = {}
            for k, v in pairs(nodeSrc._value) do tCopy[k] = v end
            nodeDst._value = tCopy
        else
            nodeDst._value = nodeSrc._value
        end
        for sName, childSrc in pairs(nodeSrc._children or {}) do
            local childDst = nodeDst:createChild(sName, childSrc._type)
            DB.copyNode(childSrc, childDst)
        end
        return true
    end
}

-- -------------------------------------------------------------
-- OOBManager Mock
-- -------------------------------------------------------------
OOBManager = {
    registerOOBMsgHandler = function(sType, fnCallback)
        if FGUMock.verbose then
            print("[OOBManager.registerOOBMsgHandler]", sType)
        end
    end,
    notifyHost = function(msg)
        if FGUMock.verbose then
            print("[OOBManager.notifyHost]", msg.type)
        end
    end
}


-- -------------------------------------------------------------
-- Interface & Comm Mocks
-- -------------------------------------------------------------
Interface = {
    _strings = {
        ["char_label_hitlocation_skull"] = "Skull",
        ["char_label_hitlocation_face"] = "Face",
        ["char_label_hitlocation_neck"] = "Neck",
        ["char_label_hitlocation_shoulder"] = "Shoulder",
        ["char_label_hitlocation_upperarm"] = "Upper Arm",
        ["char_label_hitlocation_elbow"] = "Elbow",
        ["char_label_hitlocation_forarm"] = "Forearm",
        ["char_label_hitlocation_hand"] = "Hand",
        ["char_label_hitlocation_thorax"] = "Thorax",
        ["char_label_hitlocation_chest"] = "Chest",
        ["char_label_hitlocation_back"] = "Back",
        ["char_label_hitlocation_abdomen"] = "Abdomen",
        ["char_label_hitlocation_groin"] = "Groin",
        ["char_label_hitlocation_hip"] = "Hip",
        ["char_label_hitlocation_thigh"] = "Thigh",
        ["char_label_hitlocation_knee"] = "Knee",
        ["char_label_hitlocation_calf"] = "Calf",
        ["char_label_hitlocation_feet"] = "Foot",
        ["char_label_hitlocation_jaw"] = "Jaw",
        ["char_label_hitlocation_eye"] = "Eye",
        ["char_label_hitlocation_cheek"] = "Cheek",
        ["char_label_hitlocation_nose"] = "Nose",
        ["char_label_hitlocation_ear"] = "Ear",
        ["char_label_hitlocation_mouth"] = "Mouth",
    },
    getString = function(sKey)
        if Interface._strings[sKey] then
            return Interface._strings[sKey]
        end
        return sKey
    end,
    setString = function(sKey, sVal)
        Interface._strings[sKey] = sVal
    end,
    loadStrings = function(sPath)
        local f = io.open(sPath, "r")
        if not f then return false end
        local s = f:read("*a")
        f:close()
        for k, v in s:gmatch('<string%s+name="([^"]+)">([^<]*)</string>') do
            Interface._strings[k] = v
        end
        return true
    end,
    openWindow = function(sClass, vData) end,
}
Interface.loadStrings("strings/strings_chronicle.xml")

Comm = {
    deliverChatMessage = function(msg)
        if FGUMock.verbose then
            print("[Comm.deliverChatMessage]", msg.text or "")
        end
    end,
    deliverOOBMessage = function(msg)
        if FGUMock.verbose then
            print("[Comm.deliverOOBMessage] type=", msg.type)
        end
    end
}

ActorManager = {
    getCreatureNode = function(rActor)
        if not rActor then return nil end
        if type(rActor) == "databasenode" then return rActor end
        if rActor.sCreatureNode then return DB.findNode(rActor.sCreatureNode) end
        if rActor.sCTNode then return DB.findNode(rActor.sCTNode) end
        return nil
    end,
    getCreatureNodeName = function(rActor)
        if not rActor then return "" end
        if type(rActor) == "databasenode" then return rActor.getPath() end
        return rActor.sCreatureNode or rActor.sCTNode or ""
    end,
    getCTNodeName = function(rActor)
        if not rActor then return "" end
        return rActor.sCTNode or ""
    end,
    getCTNode = function(rActor)
        if not rActor or not rActor.sCTNode then return nil end
        return DB.findNode(rActor.sCTNode)
    end,
    getDisplayName = function(rActor)
        if not rActor then return "" end
        return rActor.sName or ""
    end,
    resolveActor = function(v)
        if type(v) == "table" then return v end
        if type(v) == "string" and v ~= "" then
            return { sCTNode = v, sName = v }
        end
        return nil
    end,
    isRecordType = function(rActor, sRecordType)
        if not rActor then return false end
        if type(rActor) == "string" then
            if rActor:match("^charsheet") and (sRecordType == "charsheet" or sRecordType == "pc") then return true end
            if rActor:match("^combattracker") and (sRecordType == "ct" or sRecordType == "combattracker") then return true end
            if rActor:match("^npc") and sRecordType == "npc" then return true end
            return false
        end
        if type(rActor) == "table" then
            if rActor._path then
                if rActor._path:match("^charsheet") and (sRecordType == "charsheet" or sRecordType == "pc") then return true end
                if rActor._path:match("^npc") and sRecordType == "npc" then return true end
            end
            if rActor.sRecordType then return rActor.sRecordType == sRecordType end
            if rActor.sType then
                if rActor.sType == sRecordType then return true end
                if rActor.sType == "pc" and sRecordType == "charsheet" then return true end
                if rActor.sType == "charsheet" and sRecordType == "pc" then return true end
            end
            if rActor.sCreatureNode then
                if rActor.sCreatureNode:match("^charsheet") and (sRecordType == "charsheet" or sRecordType == "pc") then return true end
                if rActor.sCreatureNode:match("^npc") and sRecordType == "npc" then return true end
            end
            if rActor.sCTNode then
                if rActor.sCTNode:match("^combattracker") and (sRecordType == "ct" or sRecordType == "combattracker") then return true end
            end
        end
        return false
    end,
    isPC = function(rActor)
        return ActorManager.isRecordType(rActor, "pc") or ActorManager.isRecordType(rActor, "charsheet")
    end,
}

TargetingManager = {
    removeTarget = function(sSource, sTarget)
        if FGUMock.verbose then
            print("[TargetingManager.removeTarget]", sSource, "->", sTarget)
        end
    end
}

ActionsManager = {
    registerTargetingHandler = function(sRollType, fnHandler) end,
    registerModHandler = function(sRollType, fnHandler) end,
    registerResultHandler = function(sRollType, fnHandler)
        if FGUMock.verbose then
            print("[ActionsManager.registerResultHandler]", sRollType)
        end
    end,
    performAction = function(draginfo, rActor, rRoll)
        if FGUMock.verbose then
            print("[ActionsManager.performAction]", rRoll and rRoll.sType)
        end
    end,
    actionDirect = function(rActor, sRollType, tRolls, tTargets)
        if FGUMock.verbose then
            print("[ActionsManager.actionDirect]", sRollType)
        end
    end,
    total = function(rRoll)
        return rRoll and rRoll.nTotal or 0
    end,
    createActionMessage = function(rSource, rRoll)
        return { text = (rRoll and rRoll.sDesc) or "" }
    end
}

ChatManager = {
    SystemMessage = function(msg)
        if FGUMock.verbose then
            print("[ChatManager.SystemMessage]", msg)
        end
    end
}

TableManager = {
    getTableDice = function(nodeTable)
        return { "d100" }, 0
    end
}

return FGUMock
