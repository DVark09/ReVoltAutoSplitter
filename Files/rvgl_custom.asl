// Made by DVark09
state ("rvgl", "23.1030a1")
{
	byte Loading : 0x12D906D;
	int stuntStars : 0xB424F0;
	int stuntMax : 0xA8E47C4;
	byte folder : 0xB3EB40;
}

state ("rvgl", "20.0930a")
{
	byte Loading : 0x11D4421;
	int stuntStars : 0xB33CB0;
	int stuntMax : 0x63B59B4;
	byte folder : 0xB305DC;
}

startup
{
	settings.Add("StuntArena", true, "Stunt Arena");
	settings.Add("1less", false, "Max-1 Stars", "StuntArena");
}

init
{
	// Select offsets by the size of rvgl.exe in memory.
	int size = modules.First().ModuleMemorySize;
	vars.supported = true;
	if (size == 0xAAC1000) version = "23.1030a1";
	else if (size == 0x656E000) version = "20.0930a";
	else
	{
		vars.supported = false;
		print("Unsupported RVGL image size: " + size.ToString("X"));
	}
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

	if (settings["StuntArena"])
	{
		// Max-1 ends the run one star early (e.g. 19 of 20).
		int target = current.stuntMax - (settings["1less"] ? 1 : 0);
		// Split once when the count first reaches the target.
		return target > 0 && old.stuntStars < target && current.stuntStars == target;
	}
	return false;
}

reset
{
	return settings["StuntArena"] && current.Loading == 1;
}
