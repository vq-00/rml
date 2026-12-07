const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_DOWN = 2;
const INPUT_UP = 3;
const INPUT_MOVE = 3000;

PATH_POINT_COUNTS <- [ 5, 7, 9 ];

Phase <- "running";
Stage <- 0;
NextPoint <- 0;
StrokeActive <- false;
paths <- [];

function GeneratePath( pointCount )
{
	local result = [];
	local previousY = RandomInt( 280, 720 );
	for ( local i = 0; i < pointCount; i++ )
	{
		local x = 80;
		if ( i == pointCount - 1 ) x = 920;
		else if ( i > 0 ) x = 80 + ( 820 * i / ( pointCount - 1 ) ).tointeger() + RandomInt( -30, 30 );

		local y = previousY;
		if ( i > 0 )
		{
			local minY = previousY - 150, maxY = previousY + 150;
			if ( minY < 200 ) minY = 200;
			if ( maxY > 800 ) maxY = 800;
			y = RandomInt( minY, maxY );
		}
		result.push([x, y]);
		previousY = y;
	}
	return result;
}

function PathsEqual( first, second )
{
	if ( first.len() != second.len() ) return false;
	for ( local i = 0; i < first.len(); i++ )
		if ( first[i][0] != second[i][0] || first[i][1] != second[i][1] ) return false;
	return true;
}

function GeneratePaths()
{
	local previousPaths = paths, generatedPaths = [];
	for ( local i = 0; i < PATH_POINT_COUNTS.len(); i++ )
	{
		local path = GeneratePath(PATH_POINT_COUNTS[i]);
		while ( i < previousPaths.len() && PathsEqual(path, previousPaths[i]) )
			path = GeneratePath(PATH_POINT_COUNTS[i]);
		generatedPaths.push(path);
	}
	paths = generatedPaths;
}

function PathString()
{
	local result = "";
	for ( local i = 0; i < paths[Stage].len(); i++ )
	{
		if ( i > 0 ) result += ";";
		result += paths[Stage][i][0].tostring() + "," + paths[Stage][i][1].tostring();
	}
	return result;
}

function SetState()
{
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + NextPoint.tostring() + "|" + PathString() );
	local done = NextPoint;
	for ( local i = 0; i < Stage; i++ ) done += paths[i].len();
	NetProps.SetPropFloat( self, "m_flHackProgress", done.tofloat() / 21.0 );
}

function StartGame()
{
	Phase = "running";
	Stage = 0;
	NextPoint = 0;
	StrokeActive = false;
	GeneratePaths();
	SetState();
}

function Input( nInput )
{
	if ( nInput == INPUT_RESET )
	{
		if ( Phase == "complete" ) return;
		StartGame();
		return;
	}
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" ) StartGame();
		return;
	}
	if ( Phase != "running" ) return;
	if ( nInput == INPUT_DOWN ) { StrokeActive = true; return; }
	if ( nInput == INPUT_UP ) { StrokeActive = false; return; }
	if ( !StrokeActive || nInput < INPUT_MOVE || nInput >= INPUT_MOVE + 1000000 ) return;

	local packed = nInput - INPUT_MOVE;
	local x = ( packed / 1000 ).tointeger();
	local y = packed % 1000;
	if ( NextPoint >= paths[Stage].len() ) return;
	local target = paths[Stage][NextPoint];
	local dx = x - target[0], dy = y - target[1];
	if ( dx * dx + dy * dy > 55 * 55 ) return;

	NextPoint++;
	if ( NextPoint >= paths[Stage].len() )
	{
		Stage++;
		NextPoint = 0;
		if ( Stage >= paths.len() )
		{
			Phase = "complete";
			Stage = paths.len() - 1;
			NextPoint = paths[Stage].len();
			NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
			EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
		}
	}
	SetState();
}

GeneratePaths();
SetState();
