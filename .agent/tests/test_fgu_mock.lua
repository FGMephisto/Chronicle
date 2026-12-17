--
-- Test Suite: FGU Mock Environment & Utility Functions (Chronicle System)
-- Validates:
--   1. StringManager utility functions (ordinalize, split, trim, capitalize)
--   2. In-Memory DB Node Tree (createNode, setValue, getValue, getChild, getChildren, delete)
--   3. Chronicle strings XML loading
--

dofile(".agent/tests/fgu_mock.lua")

local nPass = 0
local nFail = 0

local function assertEqual(actual, expected, message)
    if actual == expected then
        nPass = nPass + 1
    else
        nFail = nFail + 1
        print(string.format("  [FAIL] %s: Expected '%s', got '%s'", message or "Assertion", tostring(expected), tostring(actual)))
    end
end

print("------------------------------------------------------------")
print("Running FGU Mock & Utility Unit Tests (Chronicle)")
print("------------------------------------------------------------")

-- 1. StringManager Tests
print("[Test] StringManager Utilities:")
assertEqual(StringManager.capitalize("kelen"), "Kelen", "Capitalize kelen")
assertEqual(StringManager.trim("  hello world  "), "hello world", "Trim spaces")
assertEqual(StringManager.ordinalize(1), "1st", "Ordinalize 1")
assertEqual(StringManager.ordinalize(2), "2nd", "Ordinalize 2")
assertEqual(StringManager.ordinalize(3), "3rd", "Ordinalize 3")
assertEqual(StringManager.ordinalize(4), "4th", "Ordinalize 4")
assertEqual(StringManager.ordinalize(11), "11th", "Ordinalize 11")
assertEqual(StringManager.ordinalize(12), "12th", "Ordinalize 12")
assertEqual(StringManager.ordinalize(13), "13th", "Ordinalize 13")
assertEqual(StringManager.ordinalize(21), "21st", "Ordinalize 21")
assertEqual(StringManager.ordinalize(24), "24th", "Ordinalize 24")

local parts = StringManager.split("Skull,Thorax,Abdomen", ",")
assertEqual(#parts, 3, "Split parts count")
assertEqual(parts[1], "Skull", "Split part 1")
assertEqual(parts[2], "Thorax", "Split part 2")
assertEqual(parts[3], "Abdomen", "Split part 3")

-- 2. DB Tree Tests
print("[Test] In-Memory DB Node Operations:")
DB.reset()

local nodeChar = DB.createNode("charsheet.id-00001")
assertEqual(nodeChar:getPath(), "charsheet.id-00001", "Node path")

DB.setValue(nodeChar, "name", "string", "Aric of House Ashford")
assertEqual(DB.getValue(nodeChar, "name", ""), "Aric of House Ashford", "DB.getValue on child")

DB.setValue("charsheet.id-00001.hp.current", "number", 12)
assertEqual(DB.getValue("charsheet.id-00001.hp.current", 0), 12, "DB.getValue via path")

local nodeHP = DB.findNode("charsheet.id-00001.hp")
assertEqual(nodeHP ~= nil, true, "DB.findNode")
assertEqual(DB.getValue(nodeHP, "current", 0), 12, "DB.getValue from parent node")

local nodeInjuries = DB.createChild(nodeHP, "injurylist")
local nodeInj1 = DB.createChild(nodeInjuries, "id-00001")
DB.setValue(nodeInj1, "name", "string", "Forearm Blunt")
DB.setValue(nodeInj1, "severity", "number", 1)

local children = DB.getChildren(nodeInjuries)
local count = 0
for _ in pairs(children) do count = count + 1 end
assertEqual(count, 1, "Injury list children count")

DB.deleteNode(nodeInj1)
local childrenAfter = DB.getChildren(nodeInjuries)
local countAfter = 0
for _ in pairs(childrenAfter) do countAfter = countAfter + 1 end
assertEqual(countAfter, 0, "Injury count after delete")

-- 3. Chronicle Strings XML Loading
print("[Test] Chronicle Strings:")
assertEqual(Interface.getString("gmid_default"), "Narrator", "Chronicle strings XML loaded")

print("------------------------------------------------------------")
print(string.format("Results: %d Passed, %d Failed", nPass, nFail))
print("------------------------------------------------------------")

if nFail > 0 then
    os.exit(1)
else
    os.exit(0)
end
