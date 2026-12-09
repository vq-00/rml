PrecacheModel( "models/barrel/barrel.mdl" );

hMMC <- null;

const fThinkTime = 0.016;

// default = texture size 512p, texture scale 0.285, scroll rate 0.25
fLeftConveyorSpeed <- 36.48 * fThinkTime;
fRightConveyorSpeed <- 36.48 * fThinkTime;
fVerticalSpeed <- 72.0 * fThinkTime;

fNextBarrelSpawnLeftTime <- Time() + RandomFloat( 3.5, 6.0 );
fNextBarrelSpawnRightTime <- 999990.0;

hLeftSpawner <- null;
hRightSpawner <- null;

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
	
	vecConveyorMoveDir <- NormalizeVector( Vector( self.GetOrigin().x - hLeftSpawner.GetOrigin().x, self.GetOrigin().y - hLeftSpawner.GetOrigin().y, 0.0 ) )
	
	AddThinkToEnt( self, "Think" );
}

EntFireByHandle( self, "RunScriptCode", "PostSpawn()", 0.1, null, null );

function Think()
{
	TrySpawnBarrels();
	
	foreach( hBarrel, Data_t in Barrels_t )
	{
		if ( hBarrel.IsValid() )
			MoveBarrel( hBarrel, Data_t );
	}

	return fThinkTime;
}

function TrySpawnBarrels()
{
	if ( Time() > fNextBarrelSpawnLeftTime )
	{
		local hBarrel = Entities.CreateByClassname( "prop_physics_override" );
		hBarrel.SetModel( "models/barrel/barrel.mdl" );
		hBarrel.SetOrigin( hLeftSpawner.GetOrigin() );
		hBarrel.SetAngles( 0.0, RandomFloat( 0.0, 360.0 ), 0.0 );
		hBarrel.__KeyValueFromString( "spawnflags", "264" );
		hBarrel.SetName( "bl_barrel" );
		hBarrel.Spawn();
		hBarrel.Activate();
		
		Barrels_t[ hBarrel ] <- [ "left", STAGE_FALLING ];
		
		fNextBarrelSpawnLeftTime <- Time() + RandomFloat( 3.5, 6.0 );
	}
	
	if ( Time() > fNextBarrelSpawnRightTime )
	{
		local hBarrel = Entities.CreateByClassname( "prop_physics_override" );
		hBarrel.SetModel( "models/barrel/barrel.mdl" );
		hBarrel.SetOrigin( hRightSpawner.GetOrigin() );
		hBarrel.SetAngles( 0.0, RandomFloat( 0.0, 360.0 ), 0.0 );
		hBarrel.__KeyValueFromString( "spawnflags", "264" );
		hBarrel.SetName( "bl_barrel" );
		hBarrel.Spawn();
		hBarrel.Activate();
		
		Barrels_t[ hBarrel ] <- [ "right", STAGE_FALLING ];
		
		fNextBarrelSpawnRightTime <- Time() + RandomFloat( 3.5, 6.0 );
	}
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
				return hBarrel.SetOrigin( Vector( vecOrigin.x, vecOrigin.y, vecOrigin.z - fVerticalSpeed ) );
				
			hBarrel.SetOrigin( Vector( vecOrigin.x, vecOrigin.y, fConveyorZ ) );
			Data_t[1] = STAGE_CONVEYOR_FIRST;
			Barrels_t[ hBarrel ] <- Data_t;
			
			return;
		}
		case STAGE_CONVEYOR_FIRST:
		{
			local fConveyorSpeed = Data_t[0] == "left" ? fLeftConveyorSpeed : fRightConveyorSpeed;
			local fMovedDistance = self.GetOrigin() - hBarrel.GetOrigin();
			fMovedDistance.z = 0.0;
			fMovedDistance = fMovedDistance.Length();

			if ( fMovedDistance < 666.0 )
				return hBarrel.SetOrigin( Vector( vecOrigin.x + vecConveyorMoveDir.x * fConveyorSpeed, vecOrigin.y + vecConveyorMoveDir.y * fConveyorSpeed, vecOrigin.z ) );
			
			hBarrel.SetOrigin( Vector( self.GetOrigin().x + vecConveyorMoveDir.x * 666.0, self.GetOrigin().y + vecConveyorMoveDir.y * 666.0, vecOrigin.z ) );
			Data_t[1] = STAGE_SLOPE;
			Barrels_t[ hBarrel ] <- Data_t;
			
			return;
		}
		case STAGE_SLOPE:
		{
			hBarrel.Destroy();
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