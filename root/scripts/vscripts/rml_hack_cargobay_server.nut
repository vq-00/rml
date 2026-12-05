const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_PLACE = 10000;
const INPUT_REMOVE = 90000;
const BOARD_SIZE = 6;

shapeDefs <- [
	[ [0,0], [1,0], [0,1], [1,1] ],
	[ [0,0], [0,1], [0,2], [1,2] ],
	[ [0,0], [1,0], [2,0], [1,1] ],
	[ [0,0], [1,0], [1,1], [2,1] ],
	[ [0,0], [1,0], [2,0], [2,1], [2,2] ],
	[ [0,0], [0,1], [1,1], [2,1], [2,2] ]
];

Phase <- "standby";
Stage <- 0;
PieceCount <- 3;
Pieces_t <- [];
Blocked_t <- [];

function LoadStage()
{
	PieceCount = 4 + Stage;
	Pieces_t = [];
	for ( local i = 0; i < PieceCount; i++ )
		Pieces_t.push({ shape = shapeDefs[i], placed = false, row = 0, col = 0, rotation = 0 });
	Blocked_t = [];
	if ( Stage >= 1 ) Blocked_t = [ 8, 20 ];
	if ( Stage >= 2 ) Blocked_t = [ 8, 14, 20, 26 ];
}

function GetCells( piece, rotation )
{
	local result = [];
	local maxX = 0, maxY = 0;
	for ( local i = 0; i < piece.shape.len(); i++ )
	{
		if ( piece.shape[i][0] > maxX ) maxX = piece.shape[i][0];
		if ( piece.shape[i][1] > maxY ) maxY = piece.shape[i][1];
	}
	for ( local i = 0; i < piece.shape.len(); i++ )
	{
		local x = piece.shape[i][0], y = piece.shape[i][1];
		local currentMaxX = maxX, currentMaxY = maxY;
		for ( local r = 0; r < rotation; r++ )
		{
			local nextX = currentMaxY - y;
			local nextY = x;
			y = nextY;
			x = nextX;
			local swap = currentMaxX; currentMaxX = currentMaxY; currentMaxY = swap;
		}
		result.push([x,y]);
	}
	return result;
}

function IsBlocked( row, col )
{
	for ( local i = 0; i < Blocked_t.len(); i++ )
		if ( Blocked_t[i] == row * BOARD_SIZE + col ) return true;
	return false;
}

function CanPlace( id, row, col, rotation )
{
	local cells = GetCells( Pieces_t[id], rotation );
	local occupied = [];
	for ( local i = 0; i < Pieces_t.len(); i++ )
	{
		if ( i == id || !Pieces_t[i].placed ) continue;
		local other = GetCells( Pieces_t[i], Pieces_t[i].rotation );
		for ( local j = 0; j < other.len(); j++ )
			occupied.push(( Pieces_t[i].row + other[j][1] ) * BOARD_SIZE + Pieces_t[i].col + other[j][0]);
	}
	for ( local i = 0; i < cells.len(); i++ )
	{
		local r = row + cells[i][1], c = col + cells[i][0];
		if ( r < 0 || r >= BOARD_SIZE || c < 0 || c >= BOARD_SIZE || IsBlocked(r,c) ) return false;
		for ( local j = 0; j < occupied.len(); j++ )
			if ( occupied[j] == r * BOARD_SIZE + c ) return false;
	}
	return true;
}

function SetState()
{
	local placements = "";
	for ( local i = 0; i < Pieces_t.len(); i++ )
	{
		if ( i > 0 ) placements += ";";
		local p = Pieces_t[i];
		placements += ( p.placed ? "1" : "0" ) + "," + p.row.tostring() + "," +
			p.col.tostring() + "," + p.rotation.tostring();
	}
	local blocks = "";
	for ( local i = 0; i < Blocked_t.len(); i++ )
	{
		if ( i > 0 ) blocks += ",";
		blocks += Blocked_t[i].tostring();
	}
	if ( blocks == "" ) blocks = "-";
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + PieceCount.tostring() + "|" + blocks + "|" + placements );
	local placed = 0;
	for ( local i = 0; i < Pieces_t.len(); i++ ) if ( Pieces_t[i].placed ) placed++;
	self.SetHackProgress( Phase == "complete" ? 1.0 : ( Stage + placed.tofloat() / PieceCount ) / 3.0 );
}

function StartGame()
{
	Phase = "running";
	Stage = 0;
	LoadStage();
	SetState();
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
		if ( Phase == "standby" ) StartGame();
		return;
	}
	if ( Phase != "running" ) return;
	if ( nInput >= INPUT_REMOVE && nInput < INPUT_REMOVE + PieceCount )
	{
		Pieces_t[nInput - INPUT_REMOVE].placed = false;
		SetState();
		return;
	}
	if ( nInput < INPUT_PLACE || nInput >= INPUT_REMOVE ) return;
	local packed = nInput - INPUT_PLACE;
	local id = ( packed / 10000 ).tointeger();
	local details = packed % 10000;
	local rotation = ( details / 1000 ).tointeger();
	local row = ( details / 100 ).tointeger() % 10;
	local col = ( details / 10 ).tointeger() % 10;
	if ( id < 0 || id >= PieceCount || rotation > 3 || row >= BOARD_SIZE || col >= BOARD_SIZE ) return;
	if ( CanPlace(id,row,col,rotation) )
	{
		Pieces_t[id].placed = true;
		Pieces_t[id].row = row;
		Pieces_t[id].col = col;
		Pieces_t[id].rotation = rotation;
		local allPlaced = true;
		for ( local i = 0; i < PieceCount; i++ ) if ( !Pieces_t[i].placed ) allPlaced = false;
		if ( allPlaced )
		{
			if ( Stage + 1 >= 3 )
			{
				Phase = "complete";
				self.SetHackProgress( 1.0 );
				EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
			}
			else { Stage++; LoadStage(); }
		}
		SetState();
	}
}

LoadStage();
SetState();
