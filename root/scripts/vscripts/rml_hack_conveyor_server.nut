const INPUT_RESET = 512;
const INPUT_SET_SPEED = 2000;
const INPUT_CONFIRM_SPEED = 4000;
const INPUT_TOGGLE_SAFETY = 8000;
const MAX_SPEED = 1500;
const SPEED_RAMP_PER_SECOND = 28.0;

Phase <- "running";
SpeedSetpoint <- 30;
SpeedSetpointUnconfirmed <- 30;
ActualSpeed <- 0.0;
MotorCurrent <- 0.0;
BeltLoad <- 0.0;
MotorTemperature <- 0.0;
Throughput <- 0.0;
BeltTension <- 0.0;
PackageCount <- 0;
PackageAccumulator <- 0.0;
LastThinkTime <- Time();
fStartTime <- Time();
bSafetyOn <- true;

hBLScript <- null;
strConveyor <- "";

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
	//Throughput = MoveToward( Throughput, ActualSpeed * 2.4, 220.0 * dt );
	Throughput = 3600.0 * PackageCount / ( Time() - fStartTime )
	BeltTension = MoveToward( BeltTension, 68.0 + ActualSpeed * 0.08 + sin( now * 0.6 ) * 0.5, 12.0 * dt );
	if ( BeltLoad > 100.0 ) BeltLoad = 100.0;
	if ( BeltTension > 100.0 ) BeltTension = 100.0;
}

function SetState()
{
	self.SetString( 0, Phase + "|" + SpeedSetpoint.tostring() + "|" + ActualSpeed.tointeger().tostring() +
		"|" + MotorCurrent.tointeger().tostring() + "|" + BeltLoad.tointeger().tostring() +
		"|" + MotorTemperature.tointeger().tostring() + "|" + Throughput.tointeger().tostring() +
		"|" + BeltTension.tointeger().tostring() + "|" + PackageCount.tostring() + "|" + SpeedSetpointUnconfirmed.tostring() + "|" + bSafetyOn.tointeger().tostring() );
}

function ResetGame()
{
	hBLScript <- Entities.FindByName( null, "bl_script" );
	if ( self.GetName() == "bl_hack_right" )
		strConveyor <- "right";
	else
		strConveyor <- "left";
	
	Phase = "running";
	SpeedSetpoint = 10;
	SpeedSetpointUnconfirmed = 10;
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

function Input( nInput )
{
	if ( nInput == INPUT_RESET )
	{
		ResetGame();
		return;
	}
	if ( Phase == "running" && nInput > INPUT_SET_SPEED && nInput < INPUT_SET_SPEED + MAX_SPEED )
	{
		SpeedSetpointUnconfirmed = nInput - INPUT_SET_SPEED;
		SetState();
		return;
	}
	
	if ( Phase == "running" && nInput == INPUT_CONFIRM_SPEED )
	{
		SpeedSetpoint = SpeedSetpointUnconfirmed;
		SetState();

		// i have no idea why but this has to be here twice
		hBLScript.GetScriptScope().SetConveyorSpeed( strConveyor, SpeedSetpoint.tofloat() / 40.0 );
		hBLScript.GetScriptScope().SetConveyorSpeed( strConveyor, SpeedSetpoint.tofloat() / 40.0 );
		
		return;
	}
	
	if ( Phase == "running" && nInput == INPUT_TOGGLE_SAFETY )
	{
		bSafetyOn = (!bSafetyOn).tointeger();
		
		if ( bSafetyOn && SpeedSetpoint > 100 )
		{
			Input( INPUT_SET_SPEED + 100 );
			Input( INPUT_CONFIRM_SPEED );
		}
		else if ( bSafetyOn && SpeedSetpointUnconfirmed > 100 )
		{
			Input( INPUT_SET_SPEED + SpeedSetpoint );
			Input( INPUT_CONFIRM_SPEED );
			return;
		}
		
		SetState();
		
		return;
	}
}

function Think()
{
	if ( Phase != "running" ) return 0.1;

	local now = Time();
	local dt = now - LastThinkTime;
	if ( dt < 0.0 ) dt = 0.0;
	if ( dt > 0.1 ) dt = 0.1;
	LastThinkTime = now;
	if ( bSafetyOn && SpeedSetpoint > 100 )
		SpeedSetpoint = 100;
	local maxSpeedChange = SPEED_RAMP_PER_SECOND * dt;
	ActualSpeed = MoveToward( ActualSpeed, SpeedSetpoint.tofloat(), maxSpeedChange );
	UpdateTelemetry( dt, now );
	SetState();
	return 0.05;
}

EntFireByHandle( self, "RunScriptCode", "ResetGame();", 0.2, null, null );
AddThinkToEnt( self, "Think" );
