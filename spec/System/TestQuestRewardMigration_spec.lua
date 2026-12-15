-- Builds saved before PoE2 1.0 keep their quest reward choices (Data/QuestRewards.lua LegacyKeys).
describe("Quest reward migration", function()
	before_each(function()
		newBuild()
	end)

	local function load(inputs, secondSet)
		local t = { '<?xml version="1.0" encoding="UTF-8"?>\n<PathOfBuilding2>\n<Build level="80" targetVersion="0_1" className="Witch" ascendClassName="None" mainSocketGroup="1"/>\n',
			'<Config activeConfigSet="1"><ConfigSet id="1">\n' }
		for _, input in ipairs(inputs) do
			t[#t + 1] = string.format('<Input name="%s" %s="%s"/>\n', input[1], type(input[2]) == "boolean" and "boolean" or "string", tostring(input[2]))
		end
		if secondSet then
			t[#t + 1] = '</ConfigSet><ConfigSet id="2">'..secondSet
		end
		t[#t + 1] = '</ConfigSet></Config>\n</PathOfBuilding2>\n'
		loadBuildFromXML(table.concat(t), "Quest migration test")
		return build.configTab.configSets[1].input
	end

	it("moves renamed quest rewards to their 1.0 key", function()
		local input = load({
			{ "questInterlude 3Kriar VillageLythara", false },
			{ "questAct 2Valley of the TitansMedallion", "30% increased Charm Effect Duration\n\t+1 Charm Slot" },
		})
		assert.is_false(input["questAct 5Blighted CryptGemcrust Skull"])
		assert.is_nil(input["questInterlude 3Kriar VillageLythara"])
		assert.are.equals("30% increased Charm Effect Duration\n\t+1 Charm Slot", input["questAct 2Valley of the TitansAncient Vows"])
		assert.is_nil(input["questAct 2Valley of the TitansMedallion"])
	end)

	it("keeps a choice already saved under the 1.0 key", function()
		local input = load({
			{ "questAct 5Blighted CryptGemcrust Skull", true },
			{ "questInterlude 3Kriar VillageLythara", false },
		})
		assert.is_true(input["questAct 5Blighted CryptGemcrust Skull"])
		assert.is_nil(input["questInterlude 3Kriar VillageLythara"])
	end)

	it("drops the removed Seven Pillars reward", function()
		local input = load({ { "questInterlude 2QimahSeven Pillars", true } })
		assert.is_nil(input["questInterlude 2QimahSeven Pillars"])
	end)

	it("preserves distinct choices across config sets, recalculation and a save/load cycle", function()
		load({})
		local defaultSpirit = build.calcsTab.mainOutput.Spirit
		local defaultLife = build.calcsTab.mainOutput.Life
		local oldLife = "questInterlude 2Khari CrossingMolten Shrine"
		local newLife = "questAct 5The CisternsMysterious Vial"
		local oldDefence = "questAct 4Eye of HinekoraTribal Medicine"
		local newDefence = "questAct 4Whakapanu IslandKarui Lesson"
		local defence = "30% increased Global Armour, Evasion and Energy Shield"
		load({ {oldLife, false}, {"questInterlude 3Kriar VillageLythara", false} },
			'<Input name="'..oldDefence..'" string="'..defence..'"/><Input name="'..oldLife..'" boolean="true"/>')
		local function check()
			local sets = build.configTab.configSets
			assert.is_false(sets[1].input[newLife])
			assert.is_true(sets[2].input[newLife])
			assert.are.equals(defence, sets[2].input[newDefence])
			assert.is_nil(sets[2].input[oldDefence])
			assert.are.equals(defaultSpirit - 40, build.calcsTab.mainOutput.Spirit)
			assert.is_true(build.calcsTab.mainOutput.Life < defaultLife)
		end
		check()
		local saved = build:SaveDB("Quest migration test")
		assert.is_nil(saved:find(oldLife, 1, true))
		loadBuildFromXML(saved, "Reload quest choices")
		check()
	end)
end)
