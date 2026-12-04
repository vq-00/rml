const DIFFICULTY = 2;
const INPUT_START = 1;
const INPUT_ROTATE_CW = 2048;
const INPUT_ROTATE_CCW = 4096;

SECTOR_COUNT <- 4;
ROTATIONS <- 4;
if ( DIFFICULTY == 0 )
{
	SECTOR_COUNT = 3;
	ROTATIONS = 4;
}
else if ( DIFFICULTY == 2 )
{
	SECTOR_COUNT = 5;
	ROTATIONS = 16;
}

SYNC_ENABLED <- false;
SyncPairs_t <- [];

Phase <- "standby";
Rot_t <- [];
TargetRot_t <- [];

function GetSyncPartner( idx )
{
	if ( !SYNC_ENABLED ) return -1;
	for ( local p = 0; p < SyncPairs_t.len(); p++ )
	{
		if ( SyncPairs_t[p][0] == idx ) return SyncPairs_t[p][1];
		if ( SyncPairs_t[p][1] == idx ) return SyncPairs_t[p][0];
	}
	return -1;
}

function GeneratePuzzle()
{
	Rot_t = [];
	TargetRot_t = [];
	for ( local i = 0; i < SECTOR_COUNT; i++ )
	{
		TargetRot_t.push( RandomInt( 0, ROTATIONS - 1 ) );
		Rot_t.push( RandomInt( 0, ROTATIONS - 1 ) );
	}

	if ( SYNC_ENABLED )
	{
		for ( local p = 0; p < SyncPairs_t.len(); p++ )
		{
			local a = SyncPairs_t[p][0];
			local b = SyncPairs_t[p][1];
			if ( a < SECTOR_COUNT && b < SECTOR_COUNT )
			{
				TargetRot_t[b] = TargetRot_t[a];
				Rot_t[b] = Rot_t[a];
			}
		}
	}

	local solved = true;
	for ( local i = 0; i < SECTOR_COUNT; i++ )
		if ( Rot_t[i] != TargetRot_t[i] ) { solved = false; break; }
	if ( solved )
	{
		local pick = 0;
		for ( local i = 0; i < SECTOR_COUNT; i++ )
			if ( GetSyncPartner( i ) == -1 ) { pick = i; break; }
		Rot_t[pick] = ( TargetRot_t[pick] + 1 ) % ROTATIONS;
	}
}

function BuildListString( values )
{
	local result = "";
	for ( local i = 0; i < values.len(); i++ )
	{
		if ( i > 0 ) result += ",";
		result += values[i].tostring();
	}
	return result;
}

function IsFullyAligned()
{
	for ( local i = 0; i < Rot_t.len(); i++ )
		if ( Rot_t[i] != TargetRot_t[i] ) return false;
	return true;
}

function SetState()
{
	self.SetString( 0, Phase + "|" + BuildListString( Rot_t ) + "|" + BuildListString( TargetRot_t ) );
	local aligned = 0;
	for ( local i = 0; i < Rot_t.len(); i++ )
		if ( Rot_t[i] == TargetRot_t[i] ) aligned++;
	NetProps.SetPropFloat( self, "m_flHackProgress", aligned.tofloat() / SECTOR_COUNT );
}

function Input( nInput )
{
	if ( nInput == INPUT_START && Phase == "standby" )
	{
		Phase = "running";
		SetState();
		return;
	}
	if ( Phase != "running" )
		return;

	local idx = -1;
	local dir = 1;
	if ( nInput >= INPUT_ROTATE_CW && nInput < INPUT_ROTATE_CW + SECTOR_COUNT )
		idx = nInput - INPUT_ROTATE_CW;
	else if ( nInput >= INPUT_ROTATE_CCW && nInput < INPUT_ROTATE_CCW + SECTOR_COUNT )
	{
		idx = nInput - INPUT_ROTATE_CCW;
		dir = ROTATIONS - 1;
	}
	if ( idx < 0 || idx >= SECTOR_COUNT )
		return;

	Rot_t[idx] = ( Rot_t[idx] + dir ) % ROTATIONS;
	local partner = GetSyncPartner( idx );
	if ( partner >= 0 && partner < SECTOR_COUNT )
		Rot_t[partner] = ( Rot_t[partner] + dir ) % ROTATIONS;

	if ( IsFullyAligned() )
	{
		Phase = "complete";
		NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
		EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
	}
	else
	{
		local aligned = 0;
		for ( local i = 0; i < SECTOR_COUNT; i++ )
			if ( Rot_t[i] == TargetRot_t[i] ) aligned++;
		NetProps.SetPropFloat( self, "m_flHackProgress", aligned.tofloat() / SECTOR_COUNT );
	}
	SetState();
}

GeneratePuzzle();
SetState();
