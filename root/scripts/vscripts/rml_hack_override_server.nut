const DIFFICULTY = 2;
const ST_OFFLINE = 0;
const ST_INITIALIZING = 1;
const ST_ONLINE = 2;
const INIT_TIME = 0.7;
const INPUT_START = 1;
const INPUT_TOGGLE = 2048;

Phase <- "standby";
Systems_t <- [];

function BuildSystems()
{
	local defs = [];
	if ( DIFFICULTY == 0 )
	{
		defs = [
			{ name = "AUX POWER", deps = [], conflicts = [], isTarget = false },
			{ name = "REACTOR", deps = [0], conflicts = [], isTarget = false },
			{ name = "COOLING", deps = [1], conflicts = [], isTarget = false },
			{ name = "LIFE SUPPORT", deps = [2], conflicts = [], isTarget = false },
			{ name = "SECURITY", deps = [3], conflicts = [], isTarget = true }
		];
	}
	else if ( DIFFICULTY == 2 )
	{
		defs = [
			{ name = "AUX POWER", deps = [], conflicts = [], isTarget = false },
			{ name = "LIFE SUPPORT", deps = [0], conflicts = [], isTarget = false },
			{ name = "COMMUNICATIONS", deps = [0], conflicts = [], isTarget = false },
			{ name = "REACTOR CONTROL", deps = [0], conflicts = [], isTarget = false },
			{ name = "VENTILATION", deps = [1], conflicts = [], isTarget = false },
			{ name = "COOLING", deps = [1, 3], conflicts = [], isTarget = false },
			{ name = "FIRE SUPPRESSION", deps = [1, 3], conflicts = [], isTarget = false },
			{ name = "EMERGENCY MODE", deps = [2, 3], conflicts = [9, 10], isTarget = false },
			{ name = "SECURITY", deps = [2, 5], conflicts = [], isTarget = false },
			{ name = "WEAPONS LOCK", deps = [8, 11], conflicts = [7], isTarget = false },
			{ name = "STEALTH MODE", deps = [2, 3, 4], conflicts = [7], isTarget = false },
			{ name = "DOOR CONTROL", deps = [5, 6], conflicts = [], isTarget = false },
			{ name = "FIREWALL", deps = [9, 10], conflicts = [], isTarget = true }
		];
	}
	else
	{
		defs = [
			{ name = "AUX POWER", deps = [], conflicts = [], isTarget = false },
			{ name = "LIFE SUPPORT", deps = [0], conflicts = [], isTarget = false },
			{ name = "COMMUNICATIONS", deps = [0], conflicts = [], isTarget = false },
			{ name = "REACTOR CONTROL", deps = [0], conflicts = [], isTarget = false },
			{ name = "COOLING", deps = [1, 3], conflicts = [], isTarget = false },
			{ name = "SECURITY", deps = [2, 4], conflicts = [], isTarget = false },
			{ name = "FIRE SUPPRESSION", deps = [1, 3], conflicts = [], isTarget = false },
			{ name = "DOOR CONTROL", deps = [5, 6], conflicts = [], isTarget = true }
		];
	}

	Systems_t = [];
	for ( local i = 0; i < defs.len(); i++ )
		Systems_t.push({
			name = defs[i].name,
			deps = defs[i].deps,
			conflicts = defs[i].conflicts,
			isTarget = defs[i].isTarget,
			state = ST_OFFLINE,
			initEnd = 0.0
		});
}

function AllPrereqsOnline( sys )
{
	for ( local i = 0; i < sys.deps.len(); i++ )
		if ( Systems_t[sys.deps[i]].state != ST_ONLINE ) return false;
	return true;
}

function FirstConflictIdx( sys )
{
	for ( local i = 0; i < sys.conflicts.len(); i++ )
	{
		local idx = sys.conflicts[i];
		local state = Systems_t[idx].state;
		if ( state == ST_ONLINE || state == ST_INITIALIZING ) return idx;
	}
	return -1;
}

function CountOnline()
{
	local online = 0;
	for ( local i = 0; i < Systems_t.len(); i++ )
		if ( Systems_t[i].state == ST_ONLINE ) online++;
	return online;
}

function TargetOnline()
{
	for ( local i = 0; i < Systems_t.len(); i++ )
		if ( Systems_t[i].isTarget && Systems_t[i].state == ST_ONLINE ) return true;
	return false;
}

function SetState()
{
	local states = "";
	for ( local i = 0; i < Systems_t.len(); i++ )
	{
		if ( i > 0 ) states += ",";
		states += Systems_t[i].state.tostring();
	}
	self.SetString( 0, Phase + "|" + states );
	local progress = CountOnline().tofloat() / ( Systems_t.len() - 1 );
	NetProps.SetPropFloat( self, "m_flHackProgress", progress );
}

function ToggleSystem( idx )
{
	if ( idx < 0 || idx >= Systems_t.len() ) return;
	local sys = Systems_t[idx];
	if ( sys.state == ST_ONLINE || sys.state == ST_INITIALIZING )
	{
		sys.state = ST_OFFLINE;
		sys.initEnd = 0.0;
		return;
	}
	if ( !AllPrereqsOnline( sys ) || FirstConflictIdx( sys ) >= 0 )
		return;
	sys.state = ST_INITIALIZING;
	sys.initEnd = Time() + INIT_TIME;
}

function Think()
{
	if ( Phase == "running" )
	{
		local now = Time();
		local changed = false;
		for ( local i = 0; i < Systems_t.len(); i++ )
		{
			local sys = Systems_t[i];
			if ( sys.state == ST_INITIALIZING && now >= sys.initEnd )
			{
				sys.state = ST_ONLINE;
				changed = true;
			}
		}
		if ( TargetOnline() )
		{
			Phase = "complete";
			NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
			EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
			changed = true;
		}
		if ( changed ) SetState();
	}
	return 0.05;
}

function Input( nInput )
{
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" )
		{
			Phase = "running";
			SetState();
		}
		return;
	}
	if ( Phase != "running" || nInput < INPUT_TOGGLE || nInput >= INPUT_TOGGLE + Systems_t.len() )
		return;
	ToggleSystem( nInput - INPUT_TOGGLE );
	if ( TargetOnline() )
	{
		Phase = "complete";
		NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
		EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
	}
	SetState();
}

BuildSystems();
SetState();
AddThinkToEnt( self, "Think" );
