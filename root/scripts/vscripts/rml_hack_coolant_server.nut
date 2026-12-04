const DIFFICULTY = 2;
const DRIFT_RATE = 0.60;
const TRANSFER_RATE = 1.80;
const VALVE_ANIM_RATE = 5.00;
const STABLE_HOLD_TIME = 1.5;
const INPUT_START = 1;
const INPUT_TOGGLE = 2048;
const CRIT_MARGIN = 15;

ZONE_COUNT <- 4;
SAFE_MIN <- 45;
SAFE_MAX <- 65;
if ( DIFFICULTY == 0 )
{
	ZONE_COUNT = 3; SAFE_MIN = 42; SAFE_MAX = 68;
}
else if ( DIFFICULTY == 2 )
{
	ZONE_COUNT = 6; SAFE_MIN = 48; SAFE_MAX = 62;
}

Phase <- "standby";
Zones_t <- [];
Valves_t <- [];
StableTimer <- 0.0;
LastTickTime <- Time();

function GetValveTopology()
{
	if ( ZONE_COUNT == 3 ) return [ [0,1], [1,2] ];
	if ( ZONE_COUNT == 4 ) return [ [0,1], [1,2], [2,3], [3,0] ];
	return [ [0,1], [1,2], [2,3], [3,4], [4,5], [5,0] ];
}

function ComputeEquilibrium( bases, openList, topo )
{
	local roots = [];
	for ( local i = 0; i < bases.len(); i++ ) roots.push( i );
	for ( local v = 0; v < openList.len(); v++ )
	{
		if ( !openList[v] ) continue;
		local a = topo[v][0], b = topo[v][1];
		local ra = a, rb = b;
		while ( roots[ra] != ra ) ra = roots[ra];
		while ( roots[rb] != rb ) rb = roots[rb];
		if ( ra != rb ) roots[ra] = rb;
	}
	for ( local i = 0; i < roots.len(); i++ )
	{
		local r = i;
		while ( roots[r] != r ) r = roots[r];
		roots[i] = r;
	}
	local sums = [], counts = [];
	for ( local i = 0; i < bases.len(); i++ ) { sums.push( 0.0 ); counts.push( 0 ); }
	for ( local i = 0; i < bases.len(); i++ )
	{
		sums[roots[i]] += bases[i];
		counts[roots[i]]++;
	}
	local result = [];
	for ( local i = 0; i < bases.len(); i++ )
		result.push( sums[roots[i]] / counts[roots[i]] );
	return result;
}

function AllInSafe( pressures )
{
	for ( local i = 0; i < pressures.len(); i++ )
		if ( pressures[i] < SAFE_MIN || pressures[i] > SAFE_MAX ) return false;
	return true;
}

function CountDiff( a, b )
{
	local count = 0;
	for ( local i = 0; i < a.len(); i++ )
		if ( a[i] != b[i] ) count++;
	return count;
}

function GeneratePuzzle()
{
	local topo = GetValveTopology();
	local total = 1;
	for ( local i = 0; i < topo.len(); i++ ) total *= 2;
	for ( local attempt = 0; attempt < 400; attempt++ )
	{
		local bases = [], startOpen = [];
		for ( local i = 0; i < ZONE_COUNT; i++ ) bases.push( RandomFloat( 12.0, 88.0 ) );
		for ( local i = 0; i < topo.len(); i++ ) startOpen.push( RandomInt( 0, 1 ) == 0 );
		if ( AllInSafe( ComputeEquilibrium( bases, startOpen, topo ) ) ) continue;

		local bestDiff = -1, bestSubset = null;
		for ( local subsetNum = 0; subsetNum < total; subsetNum++ )
		{
			local subset = [];
			for ( local v = 0; v < topo.len(); v++ )
				subset.push( ( ( subsetNum >> v ) & 1 ) != 0 );
			if ( !AllInSafe( ComputeEquilibrium( bases, subset, topo ) ) ) continue;
			local diff = CountDiff( subset, startOpen );
			if ( diff >= 2 && diff > bestDiff )
			{
				bestDiff = diff;
				bestSubset = subset;
			}
		}
		if ( bestSubset == null ) continue;
		return { bases = bases, startOpen = startOpen };
	}

	local bases = [];
	for ( local i = 0; i < ZONE_COUNT; i++ ) bases.push( 30.0 + i * 10.0 );
	local closed = [];
	for ( local i = 0; i < topo.len(); i++ ) closed.push( false );
	return { bases = bases, startOpen = closed };
}

function StartGame()
{
	local topo = GetValveTopology();
	local puzzle = GeneratePuzzle();
	local initial = ComputeEquilibrium( puzzle.bases, puzzle.startOpen, topo );
	Zones_t = [];
	for ( local i = 0; i < ZONE_COUNT; i++ )
		Zones_t.push({
			basePressure = puzzle.bases[i],
			pressure = initial[i],
			safeMin = SAFE_MIN,
			safeMax = SAFE_MAX
		});
	Valves_t = [];
	for ( local v = 0; v < topo.len(); v++ )
	{
		local open = puzzle.startOpen[v] ? 1.0 : 0.0;
		Valves_t.push({ a = topo[v][0], b = topo[v][1], openness = open, target = open });
	}
	StableTimer = 0.0;
	LastTickTime = Time();
	Phase = "running";
}

function GetZoneStatus( zone )
{
	if ( zone.pressure >= zone.safeMin && zone.pressure <= zone.safeMax ) return "safe";
	if ( zone.pressure < zone.safeMin )
		return zone.pressure < zone.safeMin - CRIT_MARGIN ? "crit_low" : "low";
	return zone.pressure > zone.safeMax + CRIT_MARGIN ? "crit_high" : "high";
}

function ClampF( value, lo, hi )
{
	if ( value < lo ) return lo;
	if ( value > hi ) return hi;
	return value;
}

function UpdateSimulation( dt )
{
	local connected = [];
	for ( local i = 0; i < Zones_t.len(); i++ ) connected.push( 0 );
	for ( local v = 0; v < Valves_t.len(); v++ )
	{
		local valve = Valves_t[v];
		local diff = valve.target - valve.openness;
		local step = VALVE_ANIM_RATE * dt;
		if ( fabs( diff ) <= step ) valve.openness = valve.target;
		else if ( diff > 0 ) valve.openness += step;
		else valve.openness -= step;
		if ( valve.openness > 0.01 )
		{
			connected[valve.a]++;
			connected[valve.b]++;
		}
	}
	for ( local i = 0; i < Zones_t.len(); i++ )
		if ( connected[i] == 0 )
			Zones_t[i].pressure += ( Zones_t[i].basePressure - Zones_t[i].pressure ) * DRIFT_RATE * dt;
	for ( local v = 0; v < Valves_t.len(); v++ )
	{
		local valve = Valves_t[v];
		if ( valve.openness <= 0.01 ) continue;
		local a = Zones_t[valve.a], b = Zones_t[valve.b];
		local flow = ( a.pressure - b.pressure ) * TRANSFER_RATE * valve.openness * dt;
		a.pressure -= flow;
		b.pressure += flow;
	}
	local allSafe = true;
	for ( local i = 0; i < Zones_t.len(); i++ )
	{
		Zones_t[i].pressure = ClampF( Zones_t[i].pressure, 0.0, 100.0 );
		if ( GetZoneStatus( Zones_t[i] ) != "safe" ) allSafe = false;
	}
	if ( allSafe ) StableTimer += dt;
	else StableTimer = 0.0;
	if ( StableTimer >= STABLE_HOLD_TIME )
	{
		Phase = "complete";
		NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
		EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
	}
}

function JoinScaledList( values, scale )
{
	if ( values.len() == 0 ) return "-";
	local result = "";
	for ( local i = 0; i < values.len(); i++ )
	{
		if ( i > 0 ) result += ",";
		result += ( values[i] * scale ).tointeger().tostring();
	}
	return result;
}

function SetState()
{
	local pressures = [];
	for ( local i = 0; i < Zones_t.len(); i++ ) pressures.push( Zones_t[i].pressure );
	local valves = "";
	for ( local i = 0; i < Valves_t.len(); i++ )
	{
		if ( i > 0 ) valves += ";";
		valves += ( Valves_t[i].openness * 100.0 ).tointeger().tostring();
		valves += ":";
		valves += ( Valves_t[i].target * 100.0 ).tointeger().tostring();
	}
	if ( valves == "" ) valves = "-";
	self.SetString( 0, Phase + "|" + ( StableTimer * 10.0 ).tointeger().tostring() + "|" +
		JoinScaledList( pressures, 10.0 ) + "|" + valves );
	if ( Phase == "running" )
		NetProps.SetPropFloat( self, "m_flHackProgress", StableTimer / STABLE_HOLD_TIME );
}

function Think()
{
	local now = Time();
	local dt = now - LastTickTime;
	if ( dt < 0.0 ) dt = 0.0;
	if ( dt > 0.15 ) dt = 0.15;
	LastTickTime = now;
	if ( Phase == "running" ) UpdateSimulation( dt );
	SetState();
	return 0.08;
}

function Input( nInput )
{
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" ) StartGame();
		SetState();
		return;
	}
	if ( Phase != "running" || nInput < INPUT_TOGGLE || nInput >= INPUT_TOGGLE + Valves_t.len() )
		return;
	local idx = nInput - INPUT_TOGGLE;
	Valves_t[idx].target = Valves_t[idx].target > 0.5 ? 0.0 : 1.0;
	SetState();
}

SetState();
AddThinkToEnt( self, "Think" );
