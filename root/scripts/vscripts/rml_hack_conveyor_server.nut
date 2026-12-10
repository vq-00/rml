const INPUT_RESET = 512;
const INPUT_SET_SPEED = 2000;
const MAX_SPEED = 100;
const SPEED_RAMP_PER_SECOND = 28.0;

Phase <- "running";
SpeedSetpoint <- 30;
ActualSpeed <- 0.0;
MotorCurrent <- 0.0;
BeltLoad <- 0.0;
MotorTemperature <- 0.0;
Throughput <- 0.0;
BeltTension <- 0.0;
PackageCount <- 0;
PackageAccumulator <- 0.0;
LastThinkTime <- Time();

function MoveToward( current, target, maxDelta )
{
	local difference = target - current;
	if ( difference > maxDelta ) return current + maxDelta;
	if ( difference < -maxDelta ) return current - maxDelta;
	return target;
}

function UpdateTelemetry( dt, now )
{
	MotorCurrent = MoveToward( MotorCurrent, 42.0 + ActualSpeed * 1.1 + sin( now * 0.7 ) * 0.4, 40.0 * dt );
	BeltLoad = MoveToward( BeltLoad, 18.0 + ActualSpeed * 0.52 + sin( now * 0.8 ) * 0.5, 65.0 * dt );
	MotorTemperature = MoveToward( MotorTemperature, 26.0 + ActualSpeed * 0.24 + sin( now * 0.4 ) * 0.3, 8.0 * dt );
	Throughput = MoveToward( Throughput, ActualSpeed * 2.4, 220.0 * dt );
	BeltTension = MoveToward( BeltTension, 68.0 + ActualSpeed * 0.08 + sin( now * 0.6 ) * 0.5, 12.0 * dt );
	if ( BeltLoad > 100.0 ) BeltLoad = 100.0;
	if ( BeltTension > 100.0 ) BeltTension = 100.0;
}

function SetState()
{
	self.SetString( 0, Phase + "|" + SpeedSetpoint.tostring() + "|" + ActualSpeed.tointeger().tostring() +
		"|" + MotorCurrent.tointeger().tostring() + "|" + BeltLoad.tointeger().tostring() +
		"|" + MotorTemperature.tointeger().tostring() + "|" + Throughput.tointeger().tostring() +
		"|" + BeltTension.tointeger().tostring() + "|" + PackageCount.tostring() );
	NetProps.SetPropFloat( self, "m_flHackProgress",
		Phase == "complete" ? 1.0 : ActualSpeed / MAX_SPEED );
}

function ResetGame()
{
	Phase = "running";
	SpeedSetpoint = RandomInt( 26, 38 );
	ActualSpeed = 0.0;
	MotorCurrent = 0.0;
	BeltLoad = 0.0;
	MotorTemperature = 0.0;
	Throughput = 0.0;
	BeltTension = 0.0;
	PackageCount = 0;
	PackageAccumulator = 0.0;
	LastThinkTime = Time();
	UpdateTelemetry( 0.0, LastThinkTime );
	SetState();
}

function CompleteGame()
{
	if ( Phase == "complete" ) return;
	Phase = "complete";
	SpeedSetpoint = MAX_SPEED;
	ActualSpeed = MAX_SPEED.tofloat();
	UpdateTelemetry( 0.0, Time() );
	SetState();
	EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
}

function Input( nInput )
{
	if ( nInput == INPUT_RESET )
	{
		if ( Phase == "complete" ) return;
		ResetGame();
		return;
	}
	if ( Phase != "running" || nInput < INPUT_SET_SPEED || nInput > INPUT_SET_SPEED + MAX_SPEED ) return;
	SpeedSetpoint = nInput - INPUT_SET_SPEED;
	SetState();
}

function Think()
{
	if ( Phase != "running" ) return 0.1;

	local now = Time();
	local dt = now - LastThinkTime;
	if ( dt < 0.0 ) dt = 0.0;
	if ( dt > 0.1 ) dt = 0.1;
	LastThinkTime = now;
	local maxSpeedChange = SPEED_RAMP_PER_SECOND * dt;
	ActualSpeed = MoveToward( ActualSpeed, SpeedSetpoint.tofloat(), maxSpeedChange );
	UpdateTelemetry( dt, now );
	PackageAccumulator += ActualSpeed * dt * 0.04;
	while ( PackageAccumulator >= 1.0 )
	{
		PackageCount++;
		PackageAccumulator -= 1.0;
	}
	if ( SpeedSetpoint == MAX_SPEED && ActualSpeed >= MAX_SPEED )
	{
		CompleteGame();
		return 0.05;
	}
	SetState();
	return 0.05;
}

ResetGame();
AddThinkToEnt( self, "Think" );
