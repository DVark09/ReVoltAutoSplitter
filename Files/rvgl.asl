// Made by DVark09
state ("rvgl", "23.1030a1")
{
	byte Loading : 0x12D906D;
	int stuntStars : 0xB424F0;
	int stuntMax : 0xA8E47C4;
	int championshipLapCounter : 0x2E34D8;
	int lapCounter : 0xA8EF940;
	byte folder : 0xB3EB40;
	byte Nhood1 : 0x25FE78;
	byte SM2 : 0x25FEF0;
	byte MS2 : 0x25FF68;
	byte BG : 0x25FFE0;
	byte Roof : 0x260058;
	byte TW1 : 0x2600D0;
	byte GT1 : 0x260148;
	byte TW2 : 0x2601C0;
	byte Nhood2 : 0x260238;
	byte TT1 : 0x2602B0;
	byte MS1 : 0x260328;
	byte SM1 : 0x2603A0;
	byte GT2 : 0x260418;
	byte TT2 : 0x260490;
}

state ("rvgl", "21.0930a")
{
	byte Loading : 0x12D6FCD;
	int stuntStars : 0xB40450;
	int stuntMax : 0xA8E2724;
	int championshipLapCounter : 0x2E1538;
	int lapCounter : 0xA8ED8A0;
	byte folder : 0xB3CA9C;
	byte Nhood1 : 0x25BDD8;
	byte SM2 : 0x25BE50;
	byte MS2 : 0x25BEC8;
	byte BG : 0x25BF40;
	byte Roof : 0x25BFB8;
	byte TW1 : 0x25C030;
	byte GT1 : 0x25C0A8;
	byte TW2 : 0x25C120;
	byte Nhood2 : 0x25C198;
	byte TT1 : 0x25C210;
	byte MS1 : 0x25C288;
	byte SM1 : 0x25C300;
	byte GT2 : 0x25C378;
	byte TT2 : 0x25C3F0;
}

startup
{
	settings.Add("AllCups", true, "All Cups");
	settings.Add("StuntArena", false, "Stunt Arena");
	settings.Add("100%", false, "100%");
	settings.Add("NG+", false, "NG+", "AllCups");
}

init
{
	// Select offsets by the size of rvgl.exe in memory.
	int size = modules.First().ModuleMemorySize;
	vars.supported = true;
	if (size == 0xAAC1000) version = "23.1030a1";
	else if (size == 0xAAC3000) version = "21.0930a";
	else
	{
		vars.supported = false;
		print("Unsupported RVGL image size: " + size.ToString("X"));
	}
	vars.split = 0;
	vars.mapNames = new List<string> { "Nhood1", "SM2", "MS2", "BG", "Roof", "TW1", "GT1", "TW2", "Nhood2", "TT1", "MS1", "SM1", "GT2", "TT2" };
}

update
{
	return vars.supported;
}

start
{
	// The menu also loads, but its track folder is empty.
	if (old.Loading == 1 && current.Loading == 0 && current.folder != 0)
	{
		vars.split = 0;
		return true;
	}
}

isLoading
{
	return current.Loading == 1;
}

split
{
	if (current.Loading != 0 || current.folder == 0) return false;

	if (settings["100%"])
	{
		// Crossing 32 on these tracks marks a cup award. The race finish already counts.
		bool cupAward = (old.Nhood1 < 32 && current.Nhood1 >= 32)
					 || (old.GT1 < 32 && current.GT1 >= 32)
					 || (old.Nhood2 < 32 && current.Nhood2 >= 32)
					 || (old.SM1 < 32 && current.SM1 >= 32);
		if (!cupAward)
		{
			var c = (IDictionary<string, object>)current;
			var o = (IDictionary<string, object>)old;
			foreach (string map in vars.mapNames)
				if ((byte)c[map] > (byte)o[map]) return true;
		}
		if (old.stuntStars == 19 && current.stuntStars == 20) return true;
	}

	// Only NG+ counts one-lap finishes here. In 100%, progress triggers the split.
	if ((settings["100%"] || settings["AllCups"])
		&& current.championshipLapCounter > (settings["NG+"] ? 0 : 1)
		&& old.lapCounter < current.lapCounter
		&& current.lapCounter == current.championshipLapCounter)
	{
		vars.split++;
		return true;
	}

	if (settings["StuntArena"])
	{
		int target = current.stuntMax;
		// Split once when the count first reaches the target.
		return target > 0 && old.stuntStars < target && current.stuntStars == target;
	}
	return false;
}

reset
{
	if (settings["100%"] || settings["AllCups"])
	{
		// All Cups returns to the menu after races 4, 8 and 12.
		if (!settings["100%"] && settings["AllCups"] && !settings["NG+"]
			&& current.folder == 0 && vars.split != 4 && vars.split != 8 && vars.split != 12)
			return true;

		var c = (IDictionary<string, object>)current;
		var o = (IDictionary<string, object>)old;
		foreach (string map in vars.mapNames)
			if ((byte)c[map] < (byte)o[map]) return true;
	}
	return settings["StuntArena"] && current.Loading == 1;
}
