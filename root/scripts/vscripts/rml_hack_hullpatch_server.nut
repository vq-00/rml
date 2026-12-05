const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_DOWN = 2;
const INPUT_UP = 3;
const INPUT_MOVE = 3000;

paths <- [
	[ [120,520], [230,445], [345,410], [455,455], [570,520] ],
	[ [100,470], [220,385], [340,410], [455,330], [590,360], [720,300], [850,360] ],
	[ [100,590], [220,500], [330,535], [450,430], [570,470], [690,360], [810,390], [930,280], [980,320] ]
];

Phase <- "standby";
Stage <- 0;
NextPoint <- 0;
StrokeActive <- false;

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
	self.SetHackProgress( done.tofloat() / 21.0 );
}

function StartGame()
{
	Phase = "running";
	Stage = 0;
	NextPoint = 0;
	StrokeActive = false;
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
			self.SetHackProgress( 1.0 );
			EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
		}
	}
	SetState();
}

SetState();
