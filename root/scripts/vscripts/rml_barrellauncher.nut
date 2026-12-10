PrecacheModel( "models/barrel/barrel.mdl" );

fThinkTime <- FrameTime() + 0.00001;

// texture size 512p, texture scale 0.285, 512.0 * 0.285 = 145.92, fSpeed = $scrollrate
const fConveyorTextureLength = 145.92;
	
// units per tick
fLeftConveyorSpeed <- 0.0;
fRightConveyorSpeed <- 0.0;
fLeftVerticalSpeed <- 0.0;
fRightVerticalSpeed <- 0.0;

fNextBarrelSpawnLeftTime <- Time() + RandomFloat( 3.5, 6.0 );
fNextBarrelSpawnRightTime <- Time() + RandomFloat( 3.5, 6.0 );

hLeftSpawner <- null;
hRightSpawner <- null;
hMMC <- null;

vecConveyorMoveDir <- null;
fConveyorZ <- self.GetOrigin().z;

const STAGE_FALLING = 0;
const STAGE_CONVEYOR_FIRST = 1;
const STAGE_SLOPE = 2;
const STAGE_CONVEYOR_LAST = 3;
const STAGE_ASCENDING = 4;

Barrels_t <- {};

function PostSpawn()
{
	hLeftSpawner <- Entities.FindByName( null, "bl_spawnarea_left" );
	hRightSpawner <- Entities.FindByName( null, "bl_spawnarea_right" );
	SetConveyorSpeed( "left", 0.25 );
	SetConveyorSpeed( "right", 0.25 );
	
	vecConveyorMoveDir <- NormalizeVector( Vector( self.GetOrigin().x - hLeftSpawner.GetOrigin().x, self.GetOrigin().y - hLeftSpawner.GetOrigin().y, 0.0 ) )
	
	AddThinkToEnt( self, "Think" );
}

EntFireByHandle( self, "RunScriptCode", "PostSpawn()", 0.1, null, null );

function SetConveyorSpeed( strConveyor, fSpeed )
{
	if ( hMMC && hMMC.IsValid() )
		return EntFireByHandle( self, "RunScriptCode", "SetConveyorSpeed( \"" + strConveyor + "\", " + fSpeed.tostring() + " )", 0.03, null, null );
	
	hMMC <- Entities.CreateByClassname( "material_modify_control" );
	hMMC.__KeyValueFromString( "materialVar", "$scrollrate" );
	hMMC.__KeyValueFromString( "materialName", "rml/conveyor_" + strConveyor );
	hMMC.SetOrigin( self.GetOrigin() );
	hMMC.Spawn();
	hMMC.Activate();
	hMMC.SetParent( Entities.FindByName( null, "bl_conveyor_" + strConveyor ) );
	
	hMMC.ValidateScriptScope();
	hMMC.GetScriptScope().bHasActionQueued <- true;
	EntFireByHandle( hMMC, "SetMaterialVar", fSpeed.tostring(), 0.0, null, null );
	EntFireByHandle( hMMC, "Kill", "", 0.01, null, null );

	if ( strConveyor == "left" )
	{
		fLeftConveyorSpeed <- fConveyorTextureLength * fSpeed * fThinkTime;
		fLeftVerticalSpeed <- 320.0 * fSpeed * fThinkTime;
		
		local fMinTime = 20.0 / pow( fLeftVerticalSpeed, 0.75 ) / fThinkTime / fConveyorTextureLength;
		local fMaxTime = fMinTime * 1.75;
		fNextBarrelSpawnLeftTime <- Time() + RandomFloat( fMinTime, fMaxTime );
	}
	else
	{
		fRightConveyorSpeed <- fConveyorTextureLength * fSpeed * fThinkTime;
		fRightVerticalSpeed <- 320.0 * fSpeed * fThinkTime;
		
		local fMinTime = 20.0 / pow( fRightVerticalSpeed, 0.75 ) / fThinkTime / fConveyorTextureLength;
		local fMaxTime = fMinTime * 1.75;
		fNextBarrelSpawnRightTime <- Time() + RandomFloat( fMinTime, fMaxTime );
	}
}

function Think()
{
	TrySpawnBarrels();
	
	foreach( hBarrel, Data_t in Barrels_t )
	{
		if ( !hBarrel.IsValid() )
		{
			Barrels_t.rawdelete( hBarrel );
			continue;
		}
		
		MoveBarrel( hBarrel, Data_t );
	}

	return fThinkTime;
}

function TrySpawnBarrels()
{
	if ( Time() > fNextBarrelSpawnLeftTime )
	{
		SpawnBarrel( "left", hLeftSpawner );
		
		local fMinTime = 20.0 / pow( fLeftVerticalSpeed, 0.75 ) / fThinkTime / fConveyorTextureLength;
		local fMaxTime = fMinTime * 1.75;
		fNextBarrelSpawnLeftTime <- Time() + RandomFloat( fMinTime, fMaxTime );
	}
	
	if ( Time() > fNextBarrelSpawnRightTime )
	{
		SpawnBarrel( "right", hRightSpawner );

		local fMinTime = 20.0 / pow( fRightVerticalSpeed, 0.75 ) / fThinkTime / fConveyorTextureLength;
		local fMaxTime = fMinTime * 1.75;
		fNextBarrelSpawnRightTime <- Time() + RandomFloat( fMinTime, fMaxTime );
	}
}

function SpawnBarrel( side, spawner )
{
	local hBarrel = Entities.CreateByClassname( "prop_physics_override" );
	local fBarrelYaw = RandomFloat( 0.0, 360.0 ); // need original yaw rotation in Data_t[2] for resetting angles
	hBarrel.SetModel( "models/barrel/barrel.mdl" );
	hBarrel.SetOrigin( spawner.GetOrigin() );
	hBarrel.SetAngles( 0.0, fBarrelYaw, 0.0 );
	hBarrel.__KeyValueFromString( "spawnflags", "264" );
	hBarrel.SetName( "bl_barrel" );
	hBarrel.Spawn();
	hBarrel.Activate();
	
	Barrels_t[ hBarrel ] <- [ side, STAGE_FALLING, fBarrelYaw ];
}

function MoveBarrel( hBarrel, Data_t )
{
	local vecOrigin = hBarrel.GetOrigin();
	local nStage = Data_t[1];

	switch( nStage )
	{
		case STAGE_FALLING:
		{
			if ( vecOrigin.z > fConveyorZ )
				return hBarrel.SetOrigin( Vector( vecOrigin.x, vecOrigin.y, vecOrigin.z - ( Data_t[0] == "right" ? fRightVerticalSpeed : fLeftVerticalSpeed ) ) );
				
			hBarrel.SetOrigin( Vector( vecOrigin.x, vecOrigin.y, fConveyorZ ) );
			Data_t[1] = STAGE_CONVEYOR_FIRST;
			Barrels_t[ hBarrel ] <- Data_t;
			
			return;
		}
		case STAGE_CONVEYOR_FIRST:
		{
			local fConveyorSpeed = Data_t[0] == "left" ? fLeftConveyorSpeed : fRightConveyorSpeed;
			local fMovedDistance = Vector( self.GetOrigin().x * fabs( vecConveyorMoveDir.x ), self.GetOrigin().y * fabs( vecConveyorMoveDir.y ), vecOrigin.z ) - vecOrigin;
			local fConveyorLength = 666.0; // from logic_script origin center until end of flat conveyor
			fMovedDistance = fMovedDistance.Length();

			if ( fMovedDistance < fConveyorLength + 28.0 )
				return hBarrel.SetOrigin( Vector( vecOrigin.x + vecConveyorMoveDir.x * fConveyorSpeed, vecOrigin.y + vecConveyorMoveDir.y * fConveyorSpeed, vecOrigin.z ) );

			hBarrel.SetOrigin( Vector( self.GetOrigin().x + vecConveyorMoveDir.x * fConveyorLength + ( Data_t[0] == "right" ? vecConveyorMoveDir.y * 448.0 : 0.0 ), self.GetOrigin().y + vecConveyorMoveDir.y * fConveyorLength + ( Data_t[0] == "right" ? vecConveyorMoveDir.x * -448.0 : 0.0 ), vecOrigin.z ) );
			Data_t[1] = STAGE_SLOPE;
			Barrels_t[ hBarrel ] <- Data_t;
			
			return;
		}
		case STAGE_SLOPE:
		{
			local fConveyorSpeed = Data_t[0] == "left" ? fLeftConveyorSpeed : fRightConveyorSpeed;
			local fSlopeLength = 144.0; // slope total length 
			local fSlopeRise = 56.0; // 60 units (slope total height) - 4 units (slope brush height)
			local fSlopeRatio = fSlopeRise / fSlopeLength;

			local fRisen = vecOrigin.z - fConveyorZ;
			if ( fRisen < 0.0 )
				fRisen = 0.0;

			local fDistOnSlope = fRisen / fSlopeRatio;
			
			// ONLY ONCE: do maths and set correct angle once on the slope, don't ask, it works
			if ( fDistOnSlope < 0.001 )
			{
				local fConveyorYaw = atan2( vecConveyorMoveDir.y, vecConveyorMoveDir.x ) * 180.0 / PI;
				local fSlopeAxisYaw = fConveyorYaw + 90.0;
				local fSlopeRoll = -atan2( fSlopeRise, fSlopeLength ) * 180.0 / PI;
				local qBarrelYaw = AngleToQuaternion( Vector( 0.0, Data_t[2], 0.0 ) );
				local qYawToSlopeAxis = AngleToQuaternion( Vector( 0.0, fSlopeAxisYaw, 0.0 ) );
				local qYawFromSlopeAxis = AngleToQuaternion( Vector( 0.0, -fSlopeAxisYaw, 0.0 ) );
				local qSlopeRoll = AngleToQuaternion( Vector( 0.0, 0.0, fSlopeRoll ) );
				local qRollAroundSlopeAxis = QuaternionMultiply(
					QuaternionMultiply( qYawToSlopeAxis, qSlopeRoll ),
					qYawFromSlopeAxis
				);
				local qFinal = QuaternionMultiply( qRollAroundSlopeAxis, qBarrelYaw );
				local angFinal = QuaternionToAngle( qFinal );

				hBarrel.SetAngles( angFinal.x, angFinal.y, angFinal.z );
			}

			// update Z origin of the barrel on the slope
			if ( fDistOnSlope < fSlopeLength )
			{
				local fNextDist = fDistOnSlope + fConveyorSpeed;
				if ( fNextDist > fSlopeLength )
					fNextDist = fSlopeLength;

				local fNewZ = fConveyorZ + ( fNextDist * fSlopeRatio );

				return hBarrel.SetOrigin( Vector(
					vecOrigin.x + vecConveyorMoveDir.x * fConveyorSpeed,
					vecOrigin.y + vecConveyorMoveDir.y * fConveyorSpeed,
					fNewZ
				) );
			}

			// Reset upright when reaching the flat top conveyor
			hBarrel.SetAngles( 0.0, Data_t[2], 0.0 );
			hBarrel.SetOrigin( Vector(
				vecOrigin.x + vecConveyorMoveDir.x * fConveyorSpeed,
				vecOrigin.y + vecConveyorMoveDir.y * fConveyorSpeed,
				fConveyorZ + fSlopeRise
			) );

			Data_t[1] = STAGE_CONVEYOR_LAST;
			Barrels_t[ hBarrel ] <- Data_t;

			return;
		}
		case STAGE_CONVEYOR_LAST:
		{
			local fConveyorSpeed = Data_t[0] == "left" ? fLeftConveyorSpeed : fRightConveyorSpeed;
			local fMovedDistance = Vector( self.GetOrigin().x * fabs( vecConveyorMoveDir.x ), self.GetOrigin().y * fabs( vecConveyorMoveDir.y ), vecOrigin.z ) - vecOrigin;
			local fConveyorLength = 906.0; // from logic_script origin center up until center of target vaccum tube, so from center to center
			fMovedDistance.z = 0.0;
			fMovedDistance = fMovedDistance.Length();

			if ( fMovedDistance < fConveyorLength + 28.0 )
				return hBarrel.SetOrigin( Vector( vecOrigin.x + vecConveyorMoveDir.x * fConveyorSpeed, vecOrigin.y + vecConveyorMoveDir.y * fConveyorSpeed, vecOrigin.z ) );
			
			hBarrel.SetOrigin( Vector( self.GetOrigin().x + vecConveyorMoveDir.x * fConveyorLength + ( Data_t[0] == "right" ? vecConveyorMoveDir.y * 448.0 : 0.0 ), self.GetOrigin().y + vecConveyorMoveDir.y * fConveyorLength + ( Data_t[0] == "right" ? vecConveyorMoveDir.x * -448.0 : 0.0 ), vecOrigin.z ) );
			Data_t[1] = STAGE_ASCENDING;
			Barrels_t[ hBarrel ] <- Data_t;
			
			return;
		}
		case STAGE_ASCENDING:
		{
			if ( vecOrigin.z < hLeftSpawner.GetOrigin().z )
				return hBarrel.SetOrigin( Vector( vecOrigin.x, vecOrigin.y, vecOrigin.z + ( Data_t[0] == "right" ? fRightVerticalSpeed : fLeftVerticalSpeed ) ) );
				
			hBarrel.Destroy();
			return;
		}
	}
}

function NormalizeVector( vec )
{
    local vecOutput = Vector( 0.0, 0.0, 0.0 );
	local mod = 0.0;

	foreach( dir in vec )
        mod += dir * dir;

    local mag = pow( mod, 0.5 );

    if ( mag == 0.0 )
		return vecOutput;

	vecOutput.x = vec.x / mag;
	vecOutput.y = vec.y / mag;
	vecOutput.z = vec.z / mag;

    return vecOutput;
}

function QuaternionMultiply( a, b )
{
	return [
		a[0] * b[0] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3],
		a[0] * b[1] + a[1] * b[0] + a[2] * b[3] - a[3] * b[2],
		a[0] * b[2] - a[1] * b[3] + a[2] * b[0] + a[3] * b[1],
		a[0] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[0]
	];
}

function AngleToQuaternion( ang )
{
	local p = ang.x * PI / 360.0;
	local y = ang.y * PI / 360.0;
	local r = ang.z * PI / 360.0;

	local cp = cos(p);
	local sp = sin(p);
	local cy = cos(y);
	local sy = sin(y);
	local cr = cos(r);
	local sr = sin(r);

	return [
		cr * cp * cy + sr * sp * sy,
		sr * cp * cy - cr * sp * sy,
		cr * sp * cy + sr * cp * sy,
		cr * cp * sy - sr * sp * cy
	];
}

function QuaternionToAngle( q )
{
	local w = q[0];
	local x = q[1];
	local y = q[2];
	local z = q[3];

	local sinPitch = 2.0 * (w * y - x * z);
	if ( sinPitch > 1.0 )
		sinPitch = 1.0;
	else if ( sinPitch < -1.0 )
		sinPitch = -1.0;

	local pitch = asin( sinPitch );
	local yaw = atan2(
		2.0 * (x * y + w * z),
		w * w + x * x - y * y - z * z
	);
	local roll = atan2(
		2.0 * (w * x + y * z),
		w * w - x * x - y * y + z * z
	);

	return Vector(
		pitch * 180.0 / PI,
		yaw * 180.0 / PI,
		roll * 180.0 / PI
	);
}
