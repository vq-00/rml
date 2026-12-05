const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_REVEAL = 1000;
const INPUT_FLAG = 2000;
const BOARD_SIZE = 8;
CELL_COUNT <- BOARD_SIZE * BOARD_SIZE;

mineLayouts <- [
	[ 10, 21, 33, 46, 55 ],
	[ 2, 13, 18, 27, 38, 49, 61 ],
	[ 5, 11, 20, 26, 34, 43, 52, 59, 62 ]
];

Phase <- "standby";
Stage <- 0;
Cells_t <- [];
Mines_t <- [];

function LoadStage()
{
	Cells_t = [];
	Mines_t = [];
	for ( local i = 0; i < CELL_COUNT; i++ ) { Cells_t.push(-1); Mines_t.push(false); }
	for ( local i = 0; i < mineLayouts[Stage].len(); i++ ) Mines_t[mineLayouts[Stage][i]] = true;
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
	for ( local i = 0; i < Cells_t.len(); i++ )
	{
		if ( i > 0 ) cells += ",";
		cells += Cells_t[i].tostring();
	}
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + cells );
	self.SetHackProgress( Phase == "complete" ? 1.0 : Stage.tofloat() / 3.0 );
}

function Input( nInput )
{
	if ( nInput == INPUT_RESET )
	{
		if ( Phase == "complete" ) return;
		Phase = "running";
		Stage = 0;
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
	if ( nInput >= INPUT_REVEAL && nInput < INPUT_REVEAL + CELL_COUNT )
		Reveal( nInput - INPUT_REVEAL );
	else if ( nInput >= INPUT_FLAG && nInput < INPUT_FLAG + CELL_COUNT )
	{
		local idx = nInput - INPUT_FLAG;
		if ( Cells_t[idx] == -1 || Cells_t[idx] == 9 ) Cells_t[idx] = -2;
		else if ( Cells_t[idx] == -2 ) Cells_t[idx] = -1;
	}
	else return;
	if ( IsSolved() )
	{
		if ( Stage + 1 >= mineLayouts.len() )
		{
			Phase = "complete";
			self.SetHackProgress( 1.0 );
			EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
		}
		else { Stage++; LoadStage(); }
	}
	SetState();
}

LoadStage();
SetState();
