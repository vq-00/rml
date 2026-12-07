const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_THRUST = 2048;

docks <- [];
hazards <- [];

Phase <- "running";
Stage <- 0;
XPos <- 130.0;
YPos <- 420.0;
VelX <- 0.0;
VelY <- 0.0;
Gas <- 1.0;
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
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + Gas.tostring() + "|" + XPos.tointeger().tostring() + "|" +
		YPos.tointeger().tostring() + "|" + VelX.tointeger().tostring() + "|" + VelY.tointeger().tostring() +
		"|" + docks[Stage][0].tointeger().tostring() + "|" + docks[Stage][1].tointeger().tostring() + "|" + obstacles );
	NetProps.SetPropFloat( self, "m_flHackProgress", Phase == "complete" ? 1.0 : Stage.tofloat() / 3.0 );
}

function StartGame()
{
	ResetGame(true);
}

function ResetGame( first = false )
{
	Phase = "running";
	Stage = 0;
	XPos = 130.0; YPos = 420.0; VelX = 0.0; VelY = 0.0;
	Gas = 1.0;
	LastTick = Time();
	if ( !first )
		SetRandomDocksAndHazards();
	SetState();
}

function SetRandomDocksAndHazards()
{
	function IsValidHazard( stagehazards, newhazard )
	{
		if ( !stagehazards.len() )
			return true;
			
		for ( local i = 0; i < stagehazards.len(); i++ )
		{
			local hazard = stagehazards[i];
			local fatness = hazard[2];
			local newfatness = newhazard[2];
			if ( ( Vector( hazard[0], hazard[1], 0.0 ) - Vector( newhazard[0], newhazard[1], 0.0 ) ).Length() < fatness + newfatness + 20.0 )
				return false;
		}
		
		return true;
	}
	
	docks <- [ [1100.0,RandomFloat( 100.0, 800.0 )], [1100.0,RandomFloat( 100.0, 800.0 )], [1100.0,RandomFloat( 100.0, 800.0 )] ];
	hazards <- [];
	for ( local i = 0; i <= 2; i++ )
	{
		local stagehazards = [];
		for ( local j = 0; j <= ( i + 2 ) * 2; j++ )
		{
			local hazard = [ RandomFloat( 400.0, 950.0 ), RandomFloat( 100.0, 800.0 ), RandomFloat( 50.0, 100.0 ) ];
			while ( !IsValidHazard( stagehazards, hazard ) )
				hazard = [ RandomFloat( 400.0, 950.0 ), RandomFloat( 100.0, 800.0 ), RandomFloat( 50.0, 150.0 ) ];
			
			stagehazards.push( hazard );
		}
		
		hazards.push( stagehazards );
	}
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
		if ( XPos < 10.0 || XPos > 1180.0 ) { VelX = -VelX * 0.55; if ( XPos < 10.0 ) XPos = 10.0; else XPos = 1180.0; }
		if ( YPos < 40.0 || YPos > 820.0 ) { VelY = -VelY * 0.55; if ( YPos < 40.0 ) YPos = 40.0; else YPos = 820.0; }
		for ( local i = 0; i < hazards[Stage].len(); i++ )
		{
			local h = hazards[Stage][i];
			local dx = 1.3 * ( XPos - h[0] ), dy = YPos - h[1];
			if ( dx * dx + dy * dy < ( h[2] + 16.0 ) * ( h[2] + 16.0 ) )
			{
				//XPos += dx * 0.15; YPos += dy * 0.15;
				VelX *= 0.75; VelY *= 0.75;
			}
		}
		local tx = XPos - docks[Stage][0], ty = YPos - docks[Stage][1];
		if ( tx * tx + ty * ty < 42.0 * 42.0 && fabs(VelX) + fabs(VelY) < 70.0 )
		{
			if ( Stage + 1 >= docks.len() )
			{
				Phase = "complete";
				NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
				EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
			}
			else { Stage++; XPos = 130.0; YPos = 420.0; VelX = 0.0; VelY = 0.0; }
		}
		SetState();
	}
	return 0;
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
	
	if ( Gas <= 0.0 )
		return;
	
	local PrevVelX = VelX;
	local PrevVelY = VelY;
	
	local dir = nInput - INPUT_THRUST;
	if ( dir == 0 ) VelX -= 45.0;
	else if ( dir == 1 ) VelX += 45.0;
	else if ( dir == 2 ) VelY -= 45.0;
	else VelY += 45.0;
	if ( VelX > 600.0 ) VelX = 600.0;
	if ( VelX < -600.0 ) VelX = -600.0;
	if ( VelY > 600.0 ) VelY = 600.0;
	if ( VelY < -600.0 ) VelY = -600.0;

	local dx = fabs( ( PrevVelX - VelX ) / PrevVelX );
	local dy = fabs( ( PrevVelY - VelY ) / PrevVelY );
	if ( dx > 1.0 )
		dx = 1.0;
	if ( dy > 1.0 )
		dy = 1.0;

	Gas -= 0.01 * dx + 0.01 * dy;
	
	if ( Gas <= 0.0 )
		Gas = 0.0;
	
	SetState();
}

SetRandomDocksAndHazards();
SetState();
AddThinkToEnt( self, "Think" );
