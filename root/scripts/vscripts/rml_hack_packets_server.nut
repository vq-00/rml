const DIFFICULTY = 1;
const DIR_UP = 1;
const DIR_RIGHT = 2;
const DIR_DOWN = 4;
const DIR_LEFT = 8;
const INPUT_START = 1;
const INPUT_ROTATE_CW = 2048;
const INPUT_ROTATE_CCW = 4096;

GRID_COLS <- 5;
GRID_ROWS <- 4;
STEP_TIME <- 0.65;
_SPAWN_INTERVAL <- 2.20;
SPAWN_HOLD_TIME <- 1.20;
MAX_ACTIVE <- 2;
PACKETS_REQUIRED <- 8;
if ( DIFFICULTY == 0 )
{
	GRID_COLS = 4; GRID_ROWS = 3;
	STEP_TIME = 0.90; _SPAWN_INTERVAL = 3.0; SPAWN_HOLD_TIME = 1.5; MAX_ACTIVE = 1;
	PACKETS_REQUIRED = 5;
}
else if ( DIFFICULTY == 2 )
{
	GRID_COLS = 6; GRID_ROWS = 4;
	STEP_TIME = 0.50; _SPAWN_INTERVAL = 1.6; SPAWN_HOLD_TIME = 1.0; MAX_ACTIVE = 3;
	PACKETS_REQUIRED = 12;
}
const LINGER_TIME = 0.7;

Phase <- "standby";
Cells_t <- [];
Packets_t <- [];
Delivered <- 0;
Lost <- 0;
Spawned <- 0;
NextSpawnTime <- 0.0;
LastTickTime <- Time();

function RotateMaskCW( mask ) { return ((mask << 1) & 15) | ((mask >> 3) & 1); }
function RotateMaskCCW( mask ) { return ((mask >> 1) & 15) | ((mask << 3) & 15); }
function OppositeDir( dir )
{
	if ( dir == DIR_UP ) return DIR_DOWN;
	if ( dir == DIR_DOWN ) return DIR_UP;
	if ( dir == DIR_LEFT ) return DIR_RIGHT;
	if ( dir == DIR_RIGHT ) return DIR_LEFT;
	return 0;
}
function ClockwiseDir( dir )
{
	if ( dir == DIR_UP ) return DIR_RIGHT;
	if ( dir == DIR_RIGHT ) return DIR_DOWN;
	if ( dir == DIR_DOWN ) return DIR_LEFT;
	if ( dir == DIR_LEFT ) return DIR_UP;
	return 0;
}
function CounterClockwiseDir( dir )
{
	if ( dir == DIR_UP ) return DIR_LEFT;
	if ( dir == DIR_LEFT ) return DIR_DOWN;
	if ( dir == DIR_DOWN ) return DIR_RIGHT;
	if ( dir == DIR_RIGHT ) return DIR_UP;
	return 0;
}
function Has( mask, dir ) { return ( mask & dir ) != 0; }

function RandomInteriorMask()
{
	local corners = [ 3, 6, 12, 9 ];
	return corners[ RandomInt( 0, corners.len() - 1 ) ];
}

function InitializeNetwork()
{
	Cells_t = [];
	for ( local r = 0; r < GRID_ROWS; r++ )
		for ( local c = 0; c < GRID_COLS; c++ )
		{
			local mask, canRotate;
			if ( c == 0 ) { mask = DIR_RIGHT; canRotate = false; }
			else if ( c == GRID_COLS - 1 ) { mask = DIR_LEFT; canRotate = false; }
			else { mask = RandomInteriorMask(); canRotate = true; }
			Cells_t.push({ mask = mask, canRotate = canRotate });
		}
}

function ChooseDest( inputRow )
{
	local parityOffset = GRID_COLS % 2;
	local options = [];
	for ( local r = 0; r < GRID_ROWS; r++ )
		if ( r % 2 == ( inputRow + parityOffset ) % 2 ) options.push( r );
	if ( options.len() == 0 ) return inputRow;
	return options[RandomInt( 0, options.len() - 1 )];
}

function StartGame()
{
	Packets_t = [];
	Delivered = 0;
	Lost = 0;
	Spawned = 0;
	NextSpawnTime = Time() + 1.0;
	LastTickTime = Time();
	Phase = "running";
}

function ActiveCount()
{
	local count = 0;
	for ( local i = 0; i < Packets_t.len(); i++ )
		if ( Packets_t[i].state == "flying" ) count++;
	return count;
}

function IsInputBusy( row )
{
	for ( local i = 0; i < Packets_t.len(); i++ )
	{
		local packet = Packets_t[i];
		if ( packet.state == "flying" && packet.r == row && packet.c == 0 ) return true;
	}
	return false;
}

function TrySpawn()
{
	if ( ActiveCount() >= MAX_ACTIVE ) return;
	local available = [];
	for ( local r = 0; r < GRID_ROWS; r++ )
		if ( !IsInputBusy( r ) ) available.push( r );
	if ( available.len() == 0 ) return;
	local row = available[RandomInt( 0, available.len() - 1 )];
	Packets_t.push({
		r = row, c = 0, dir = DIR_RIGHT, progress = 0.0,
		dest = ChooseDest( row ), state = "flying", id = Spawned + 1,
		endTime = 0.0, holdTime = SPAWN_HOLD_TIME
	});
	Spawned++;
}

function ChooseExitDir( mask, moveDir )
{
	if ( Has( mask, moveDir ) ) return moveDir;
	local cw = ClockwiseDir( moveDir );
	if ( Has( mask, cw ) ) return cw;
	local ccw = CounterClockwiseDir( moveDir );
	if ( Has( mask, ccw ) ) return ccw;
	return 0;
}

function MarkLost( packet )
{
	packet.state = "lost";
	packet.endTime = Time();
	packet.dir = 0;
	Lost++;
}

function AdvancePacket( packet )
{
	if ( packet.dir == 0 ) { MarkLost( packet ); return; }
	local dr = 0, dc = 0;
	if ( packet.dir == DIR_UP ) dr = -1;
	else if ( packet.dir == DIR_DOWN ) dr = 1;
	else if ( packet.dir == DIR_LEFT ) dc = -1;
	else if ( packet.dir == DIR_RIGHT ) dc = 1;
	local nr = packet.r + dr, nc = packet.c + dc;
	if ( nc < 0 || nc >= GRID_COLS || nr < 0 || nr >= GRID_ROWS )
	{
		MarkLost( packet );
		return;
	}
	packet.r = nr;
	packet.c = nc;
	if ( nc == GRID_COLS - 1 )
	{
		if ( nr == packet.dest )
		{
			packet.state = "delivered";
			Delivered++;
		}
		else
		{
			packet.state = "lost";
			Lost++;
		}
		packet.endTime = Time();
		packet.dir = 0;
		return;
	}
	if ( nc == 0 ) { MarkLost( packet ); return; }
	local cell = Cells_t[nr * GRID_COLS + nc];
	if ( !Has( cell.mask, OppositeDir( packet.dir ) ) )
	{
		MarkLost( packet );
		return;
	}
	packet.dir = ChooseExitDir( cell.mask, packet.dir );
	if ( packet.dir == 0 ) MarkLost( packet );
}

function UpdatePackets( dt )
{
	for ( local i = 0; i < Packets_t.len(); i++ )
	{
		local packet = Packets_t[i];
		if ( packet.state != "flying" ) continue;
		if ( packet.holdTime > 0.0 )
		{
			packet.holdTime -= dt;
			if ( packet.holdTime < 0.0 ) packet.holdTime = 0.0;
			continue;
		}
		packet.progress += dt / STEP_TIME;
		while ( packet.progress >= 1.0 && packet.state == "flying" )
		{
			packet.progress -= 1.0;
			AdvancePacket( packet );
		}
	}
}

function PrunePackets()
{
	local now = Time(), keep = [];
	for ( local i = 0; i < Packets_t.len(); i++ )
	{
		local packet = Packets_t[i];
		if ( packet.state == "flying" || now - packet.endTime < LINGER_TIME )
			keep.push( packet );
	}
	Packets_t = keep;
}

function SetState()
{
	local cells = "";
	for ( local i = 0; i < Cells_t.len(); i++ )
	{
		if ( i > 0 ) cells += ",";
		cells += Cells_t[i].mask.tostring();
	}
	local packets = "";
	for ( local i = 0; i < Packets_t.len(); i++ )
	{
		local packet = Packets_t[i];
		if ( i > 0 ) packets += ";";
		local state = packet.state == "flying" ? 0 : ( packet.state == "delivered" ? 1 : 2 );
		local linger = packet.state == "flying" ? 0 :
			( ( LINGER_TIME - ( Time() - packet.endTime ) ) * 100.0 ).tointeger();
		packets += packet.r.tostring() + "," + packet.c.tostring() + "," +
			packet.dir.tostring() + "," + ( packet.progress * 1000.0 ).tointeger().tostring() + "," +
			packet.dest.tostring() + "," + state.tostring() + "," + packet.id.tostring() + "," +
			( packet.holdTime * 100.0 ).tointeger().tostring() + "," + linger.tostring();
	}
	if ( packets == "" ) packets = "-";
	self.SetString( 0, Phase + "|" + Delivered.tostring() + "|" + Lost.tostring() + "|" + cells + "|" + packets );
	NetProps.SetPropFloat( self, "m_flHackProgress", Delivered.tofloat() / PACKETS_REQUIRED );
}

function Think()
{
	local now = Time();
	local dt = now - LastTickTime;
	if ( dt < 0.0 ) dt = 0.0;
	if ( dt > 0.15 ) dt = 0.15;
	LastTickTime = now;
	if ( Phase == "running" )
	{
		UpdatePackets( dt );
		PrunePackets();
		if ( now >= NextSpawnTime )
		{
			TrySpawn();
			NextSpawnTime = now + _SPAWN_INTERVAL;
		}
		if ( Delivered >= PACKETS_REQUIRED )
		{
			Phase = "complete";
			NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
			EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
		}
	}
	SetState();
	return 0;
}

function Input( nInput )
{
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" ) StartGame();
		SetState();
		return;
	}
	if ( Phase != "running" ) return;
	local idx = -1;
	if ( nInput >= INPUT_ROTATE_CW && nInput < INPUT_ROTATE_CW + Cells_t.len() )
		idx = nInput - INPUT_ROTATE_CW;
	else if ( nInput >= INPUT_ROTATE_CCW && nInput < INPUT_ROTATE_CCW + Cells_t.len() )
		idx = nInput - INPUT_ROTATE_CCW;
	if ( idx < 0 || idx >= Cells_t.len() || !Cells_t[idx].canRotate ) return;
	if ( nInput >= INPUT_ROTATE_CCW )
		Cells_t[idx].mask = RotateMaskCCW( Cells_t[idx].mask );
	else
		Cells_t[idx].mask = RotateMaskCW( Cells_t[idx].mask );
	SetState();
}

InitializeNetwork();
SetState();
AddThinkToEnt( self, "Think" );
