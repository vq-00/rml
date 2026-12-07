const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_ANGLE = 2048;
const INPUT_POWER = 3000;
const INPUT_LAUNCH = 4000;
const PI = 3.14159265;

FIELD_TEMPLATES <- [
	[ 440.0, 500.0, 880.0, 360.0, 1500000.0 ],
	[ 510.0, 390.0, 900.0, 250.0, 1900000.0 ],
	[ 610.0, 610.0, 950.0, 300.0, 2300000.0 ]
];

fields <- [];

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
Asteroids_t <- [];
ImpactUntil <- 0.0;
LastTick <- Time();

function GenerateFields()
{
	fields = [];
	for ( local i = 0; i < FIELD_TEMPLATES.len(); i++ )
	{
		local template = FIELD_TEMPLATES[i];
		fields.push([
			template[0] + RandomFloat( -50.0, 50.0 ),
			template[1] + RandomFloat( -50.0, 50.0 ),
			template[2] + RandomFloat( -50.0, 50.0 ),
			template[3] + RandomFloat( -50.0, 50.0 ),
			template[4] * RandomFloat( 0.9, 1.1 )
		]);
	}
}

function GenerateAsteroids()
{
	Asteroids_t = [];
	local field = fields[Stage];
	for ( local i = 0; i < 3; i++ )
	{
		local x = 0.0, y = 0.0, radius = RandomFloat( 28.0, 42.0 );
		local attempts = 0, valid = false;
		while ( !valid && attempts < 32 )
		{
			x = RandomFloat( 80.0, 1120.0 );
			y = RandomFloat( 90.0, 810.0 );
			valid = true;
			local targetX = x - field[2], targetY = y - field[3];
			local wellX = x - field[0], wellY = y - field[1];
			local startX = x - 120.0, startY = y - 760.0;
			if ( targetX * targetX + targetY * targetY < 120.0 * 120.0 ) valid = false;
			if ( wellX * wellX + wellY * wellY < 100.0 * 100.0 ) valid = false;
			if ( startX * startX + startY * startY < 180.0 * 180.0 ) valid = false;
			for ( local j = 0; j < Asteroids_t.len(); j++ )
			{
				local dx = x - Asteroids_t[j].x, dy = y - Asteroids_t[j].y;
				local minDistance = radius + Asteroids_t[j].radius + 30.0;
				if ( dx * dx + dy * dy < minDistance * minDistance ) valid = false;
			}
			attempts++;
		}
		local direction = RandomFloat( 0.0, 2.0 * PI );
		local speed = RandomFloat( 45.0, 85.0 );
		Asteroids_t.push({
			x = x, y = y,
			vx = cos( direction ) * speed,
			vy = sin( direction ) * speed,
			radius = radius
		});
	}
}

function UpdateAsteroids( dt )
{
	for ( local i = 0; i < Asteroids_t.len(); i++ )
	{
		local asteroid = Asteroids_t[i];
		asteroid.x += asteroid.vx * dt;
		asteroid.y += asteroid.vy * dt;
		local minX = 45.0 + asteroid.radius, maxX = 1155.0 - asteroid.radius;
		local minY = 45.0 + asteroid.radius, maxY = 855.0 - asteroid.radius;
		if ( asteroid.x < minX ) { asteroid.x = minX; asteroid.vx = fabs( asteroid.vx ); }
		else if ( asteroid.x > maxX ) { asteroid.x = maxX; asteroid.vx = -fabs( asteroid.vx ); }
		if ( asteroid.y < minY ) { asteroid.y = minY; asteroid.vy = fabs( asteroid.vy ); }
		else if ( asteroid.y > maxY ) { asteroid.y = maxY; asteroid.vy = -fabs( asteroid.vy ); }
	}
}

function AsteroidString()
{
	local result = "";
	for ( local i = 0; i < Asteroids_t.len(); i++ )
	{
		if ( i > 0 ) result += ";";
		result += Asteroids_t[i].x.tointeger().tostring() + "," +
			Asteroids_t[i].y.tointeger().tostring() + "," +
			Asteroids_t[i].radius.tointeger().tostring();
	}
	return result == "" ? "-" : result;
}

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
		"," + fields[Stage][4].tointeger().tostring() + "|" + trail + "|" + AsteroidString() +
		"|" + ( Time() < ImpactUntil ? "1" : "0" ) );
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
	GenerateFields();
	ImpactUntil = 0.0;
	GenerateAsteroids();
	ResetShot();
	LastTick = Time();
	SetState();
}

function RestartStage()
{
	Angle = 45;
	Power = 3;
	GenerateAsteroids();
	ResetShot();
}

function Think()
{
	local now = Time();
	local dt = now - LastTick;
	if ( dt < 0.0 ) dt = 0.0;
	if ( dt > 0.08 ) dt = 0.08;
	LastTick = now;
	if ( Phase == "running" )
	{
		UpdateAsteroids( dt );
		if ( Flying )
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
			local hitAsteroid = false;
			for ( local i = 0; i < Asteroids_t.len(); i++ )
			{
				local asteroid = Asteroids_t[i];
				local ax = XPos - asteroid.x, ay = YPos - asteroid.y;
				local hitRadius = asteroid.radius + 18.0;
				if ( ax * ax + ay * ay < hitRadius * hitRadius )
				{
					hitAsteroid = true;
					break;
				}
			}
			if ( hitAsteroid )
			{
				ImpactUntil = now + 0.9;
				RestartStage();
			}
			else
			{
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
					else
					{
						Stage++;
						Angle = 45;
						Power = 3;
						GenerateAsteroids();
						ResetShot();
					}
				}
				else if ( XPos < 0.0 || XPos > 1200.0 || YPos < 0.0 || YPos > 900.0 )
					ResetShot();
			}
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

GenerateFields();
GenerateAsteroids();
SetState();
AddThinkToEnt( self, "Think" );
