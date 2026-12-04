const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_THRUST = 2048;

docks <- [ [850.0,170.0], [840.0,820.0], [1050.0,210.0] ];
hazards <- [ [ [520.0,430.0,90.0] ], [ [470.0,370.0,80.0], [680.0,620.0,95.0] ], [ [430.0,250.0,85.0], [650.0,520.0,100.0], [930.0,690.0,75.0] ] ];

Phase <- "standby";
Stage <- 0;
XPos <- 130.0;
YPos <- 760.0;
VelX <- 0.0;
VelY <- 0.0;
LastTick <- Time();

function SetState()
{
	local obstacles = "";
	for ( local i = 0; i < hazards[Stage].len(); i++ )
	{
		if ( i > 0 ) obstacles += ";";
		obstacles += hazards[Stage][i][0].tointeger().tostring() + "," +
			hazards[Stage][i][1].tointeger().tostring() + "," + hazards[Stage][i][2].tointeger().tostring();
	}
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + XPos.tointeger().tostring() + "|" +
		YPos.tointeger().tostring() + "|" + VelX.tointeger().tostring() + "|" + VelY.tointeger().tostring() +
		"|" + docks[Stage][0].tointeger().tostring() + "|" + docks[Stage][1].tointeger().tostring() + "|" + obstacles );
	self.SetHackProgress( Phase == "complete" ? 1.0 : Stage.tofloat() / 3.0 );
}

function StartGame()
{
	ResetGame();
}

function ResetGame()
{
	Phase = "running";
	Stage = 0;
	XPos = 130.0; YPos = 760.0; VelX = 0.0; VelY = 0.0;
	LastTick = Time();
	SetState();
}

function Think()
{
	local now = Time();
	local dt = now - LastTick;
	if ( dt < 0.0 ) dt = 0.0;
	if ( dt > 0.12 ) dt = 0.12;
	LastTick = now;
	if ( Phase == "running" )
	{
		XPos += VelX * dt;
		YPos += VelY * dt;
		VelX *= 0.985;
		VelY *= 0.985;
		if ( XPos < 60.0 || XPos > 1140.0 ) { VelX = -VelX * 0.55; if ( XPos < 60.0 ) XPos = 60.0; else XPos = 1140.0; }
		if ( YPos < 120.0 || YPos > 840.0 ) { VelY = -VelY * 0.55; if ( YPos < 120.0 ) YPos = 120.0; else YPos = 840.0; }
		for ( local i = 0; i < hazards[Stage].len(); i++ )
		{
			local h = hazards[Stage][i];
			local dx = XPos - h[0], dy = YPos - h[1];
			if ( dx * dx + dy * dy < ( h[2] + 24.0 ) * ( h[2] + 24.0 ) )
			{
				XPos += dx * 0.15; YPos += dy * 0.15;
				VelX += dx * 0.03; VelY += dy * 0.03;
			}
		}
		local tx = XPos - docks[Stage][0], ty = YPos - docks[Stage][1];
		if ( tx * tx + ty * ty < 42.0 * 42.0 && fabs(VelX) + fabs(VelY) < 70.0 )
		{
			if ( Stage + 1 >= docks.len() )
			{
				Phase = "complete";
				self.SetHackProgress( 1.0 );
			}
			else { Stage++; XPos = 130.0; YPos = 760.0; VelX = 0.0; VelY = 0.0; }
		}
		SetState();
	}
	return 0.05;
}

function Input( nInput )
{
	if ( nInput == INPUT_RESET )
	{
		if ( Phase == "complete" ) return;
		ResetGame();
		return;
	}
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" ) StartGame();
		return;
	}
	if ( Phase != "running" || nInput < INPUT_THRUST || nInput >= INPUT_THRUST + 4 ) return;
	local dir = nInput - INPUT_THRUST;
	if ( dir == 0 ) VelX -= 45.0;
	else if ( dir == 1 ) VelX += 45.0;
	else if ( dir == 2 ) VelY -= 45.0;
	else VelY += 45.0;
	if ( VelX > 180.0 ) VelX = 180.0;
	if ( VelX < -180.0 ) VelX = -180.0;
	if ( VelY > 180.0 ) VelY = 180.0;
	if ( VelY < -180.0 ) VelY = -180.0;
	SetState();
}

SetState();
AddThinkToEnt( self, "Think" );
