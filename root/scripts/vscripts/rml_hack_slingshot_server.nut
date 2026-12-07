const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_ANGLE = 2048;
const INPUT_POWER = 3000;
const INPUT_LAUNCH = 4000;
const PI = 3.14159265;

fields <- [
	[ 440.0, 500.0, 880.0, 360.0, 1500000.0 ],
	[ 510.0, 390.0, 900.0, 250.0, 1900000.0 ],
	[ 610.0, 610.0, 950.0, 300.0, 2300000.0 ]
];

Phase <- "running";
Stage <- 0;
Angle <- 45;
Power <- 3;
XPos <- 120.0;
YPos <- 760.0;
VelX <- 0.0;
VelY <- 0.0;
Flying <- false;
Trail_t <- [];
LastTick <- Time();

function ResetShot()
{
	Flying = false;
	XPos = 120.0;
	YPos = 760.0;
	VelX = 0.0;
	VelY = 0.0;
	Trail_t = [];
}

function SetState()
{
	local trail = "";
	for ( local i = 0; i < Trail_t.len(); i++ )
	{
		if ( i > 0 ) trail += ";";
		trail += Trail_t[i][0].tointeger().tostring() + "," + Trail_t[i][1].tointeger().tostring();
	}
	if ( trail == "" ) trail = "-";
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + Angle.tostring() + "|" + Power.tostring() +
		"|" + XPos.tointeger().tostring() + "|" + YPos.tointeger().tostring() + "|" + ( Flying ? "1" : "0" ) +
		"|" + fields[Stage][0].tointeger().tostring() + "," + fields[Stage][1].tointeger().tostring() +
		"," + fields[Stage][2].tointeger().tostring() + "," + fields[Stage][3].tointeger().tostring() +
		"," + fields[Stage][4].tointeger().tostring() + "|" + trail );
	NetProps.SetPropFloat( self, "m_flHackProgress", Phase == "complete" ? 1.0 : Stage.tofloat() / fields.len() );
}

function Launch()
{
	if ( Flying ) return;
	local radians = Angle.tofloat() * PI / 180.0;
	local speed = 120.0 + Power * 45.0;
	VelX = cos(radians) * speed;
	VelY = -sin(radians) * speed;
	Flying = true;
	Trail_t = [];
	LastTick = Time();
}

function ResetGame()
{
	Phase = "running";
	Stage = 0;
	Angle = 45;
	Power = 3;
	ResetShot();
	LastTick = Time();
	SetState();
}

function Think()
{
	local now = Time();
	local dt = now - LastTick;
	if ( dt < 0.0 ) dt = 0.0;
	if ( dt > 0.08 ) dt = 0.08;
	LastTick = now;
	if ( Phase == "running" && Flying )
	{
		local dx = fields[Stage][0] - XPos, dy = fields[Stage][1] - YPos;
		local distSq = dx * dx + dy * dy;
		if ( distSq < 100.0 ) distSq = 100.0;
		local dist = sqrt(distSq);
		local accel = fields[Stage][4] / distSq;
		VelX += dx / dist * accel * dt;
		VelY += dy / dist * accel * dt;
		XPos += VelX * dt;
		YPos += VelY * dt;
		if ( Trail_t.len() == 0 || fabs(XPos - Trail_t[Trail_t.len()-1][0]) + fabs(YPos - Trail_t[Trail_t.len()-1][1]) > 25.0 )
		{
			Trail_t.push([XPos,YPos]);
			if ( Trail_t.len() > 24 ) Trail_t.remove(0);
		}
		local tx = XPos - fields[Stage][2], ty = YPos - fields[Stage][3];
		if ( tx * tx + ty * ty < 48.0 * 48.0 )
		{
			if ( Stage + 1 >= fields.len() )
			{
				Phase = "complete";
				Flying = false;
				NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
				EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
			}
			else { Stage++; Angle = 45; Power = 3; ResetShot(); }
		}
		else if ( XPos < 0.0 || XPos > 1200.0 || YPos < 0.0 || YPos > 900.0 )
			ResetShot();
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
		if ( Phase == "standby" ) Phase = "running";
		SetState();
		return;
	}
	if ( Phase != "running" ) return;
	if ( nInput >= INPUT_ANGLE && nInput < INPUT_ANGLE + 91 && !Flying )
		Angle = 15 + nInput - INPUT_ANGLE;
	else if ( nInput >= INPUT_POWER && nInput < INPUT_POWER + 5 && !Flying )
		Power = nInput - INPUT_POWER + 1;
	else if ( nInput == INPUT_LAUNCH ) Launch();
	else return;
	SetState();
}

SetState();
AddThinkToEnt( self, "Think" );
