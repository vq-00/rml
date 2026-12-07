const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_REVEAL = 1000;
const INPUT_FLAG = 2000;
const BOARD_SIZE = 8;
const MINE_COUNT = 8;
CELL_COUNT <- BOARD_SIZE * BOARD_SIZE;

Phase <- "running";
Stage <- 0;
Lives <- 3;
Cells_t <- [];
Mines_t <- [];
StageMinePositions_t <- [];
HitPending <- false;
HitResetTime <- 0.0;

function GenerateStage()
{
	local available = [];
	for ( local i = 0; i < CELL_COUNT; i++ ) available.push(i);
	StageMinePositions_t = [];
	for ( local i = 0; i < MINE_COUNT; i++ )
	{
		local pick = RandomInt( i, CELL_COUNT - 1 );
		local swap = available[i];
		available[i] = available[pick];
		available[pick] = swap;
		StageMinePositions_t.push(available[i]);
	}
}

function LoadStage()
{
	Cells_t = [];
	Mines_t = [];
	for ( local i = 0; i < CELL_COUNT; i++ ) { Cells_t.push(-1); Mines_t.push(false); }
	for ( local i = 0; i < StageMinePositions_t.len(); i++ )
		Mines_t[StageMinePositions_t[i]] = true;
}

function AdjacentMines( idx )
{
	local row = ( idx / BOARD_SIZE ).tointeger(), col = idx % BOARD_SIZE, count = 0;
	for ( local y = -1; y <= 1; y++ )
		for ( local x = -1; x <= 1; x++ )
		{
			if ( x == 0 && y == 0 ) continue;
			local r = row + y, c = col + x;
			if ( r >= 0 && r < BOARD_SIZE && c >= 0 && c < BOARD_SIZE && Mines_t[r * BOARD_SIZE + c] ) count++;
		}
	return count;
}

function Reveal( idx )
{
	if ( idx < 0 || idx >= CELL_COUNT || Cells_t[idx] != -1 ) return;
	if ( Mines_t[idx] ) { Cells_t[idx] = 9; return; }
	Cells_t[idx] = AdjacentMines(idx);
	if ( Cells_t[idx] != 0 ) return;
	local row = ( idx / BOARD_SIZE ).tointeger(), col = idx % BOARD_SIZE;
	for ( local y = -1; y <= 1; y++ )
		for ( local x = -1; x <= 1; x++ )
		{
			local r = row + y, c = col + x;
			if ( r >= 0 && r < BOARD_SIZE && c >= 0 && c < BOARD_SIZE )
				if ( Cells_t[r * BOARD_SIZE + c] == -1 && !Mines_t[r * BOARD_SIZE + c] )
					Reveal( r * BOARD_SIZE + c );
		}
}

function IsSolved()
{
	for ( local i = 0; i < CELL_COUNT; i++ )
	{
		if ( Mines_t[i] && Cells_t[i] != -2 ) return false;
		if ( !Mines_t[i] && Cells_t[i] < 0 ) return false;
	}
	return true;
}

function SetState()
{
	local cells = "";
	local resolved = 0;
	for ( local i = 0; i < Cells_t.len(); i++ )
	{
		if ( i > 0 ) cells += ",";
		cells += Cells_t[i].tostring();
		if ( ( Cells_t[i] >= 0 && Cells_t[i] <= 8 ) || Cells_t[i] == -2 ) resolved++;
	}
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + Lives.tostring() + "|" +
		( HitPending ? "1" : "0" ) + "|" + cells );
	NetProps.SetPropFloat( self, "m_flHackProgress", Phase == "complete" ? 1.0 : resolved.tofloat() / CELL_COUNT );
}

function Think()
{
	if ( HitPending && Time() >= HitResetTime )
	{
		HitPending = false;
		HitResetTime = 0.0;
		if ( Lives <= 0 )
		{
			Stage = 0;
			Lives = 3;
			GenerateStage();
		}
		LoadStage();
		SetState();
	}
	return 0.05;
}

function Input( nInput )
{
	if ( nInput == INPUT_RESET )
	{
		if ( Phase == "complete" ) return;
		Phase = "running";
		Stage = 0;
		Lives = 3;
		HitPending = false;
		HitResetTime = 0.0;
		GenerateStage();
		LoadStage();
		SetState();
		return;
	}
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" ) Phase = "running";
		SetState();
		return;
	}
	if ( Phase != "running" ) return;
	if ( HitPending ) return;
	if ( nInput >= INPUT_REVEAL && nInput < INPUT_REVEAL + CELL_COUNT )
	{
		local idx = nInput - INPUT_REVEAL;
		if ( Cells_t[idx] == -1 && Mines_t[idx] )
		{
			Cells_t[idx] = 9;
			Lives--;
			HitPending = true;
			HitResetTime = Time() + 1.0;
			SetState();
			return;
		}
		Reveal( idx );
	}
	else if ( nInput >= INPUT_FLAG && nInput < INPUT_FLAG + CELL_COUNT )
	{
		local idx = nInput - INPUT_FLAG;
		if ( Cells_t[idx] == -1 || Cells_t[idx] == 9 ) Cells_t[idx] = -2;
		else if ( Cells_t[idx] == -2 ) Cells_t[idx] = -1;
	}
	else return;
	if ( IsSolved() )
	{
		Phase = "complete";
		NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
		EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
	}
	SetState();
}

GenerateStage();
LoadStage();
SetState();
AddThinkToEnt( self, "Think" );
