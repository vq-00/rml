const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_CAPTURE = 1000000;
const LOCK_SPEED_INCREASE_PER_STAGE = 0.25;

Phase <- "running";
Stage <- 0;
Targets_t <- [];
LastTick <- Time();

function LoadStage()
{
	Targets_t = [];
	local count = 3 + Stage * 2;
	local slots = [
		[ 220.0, 230.0 ], [ 500.0, 230.0 ], [ 780.0, 230.0 ],
		[ 220.0, 450.0 ], [ 500.0, 450.0 ], [ 780.0, 450.0 ],
		[ 220.0, 670.0 ], [ 500.0, 670.0 ], [ 780.0, 670.0 ]
	];
	for ( local i = slots.len() - 1; i > 0; i-- )
	{
		local j = RandomInt( 0, i );
		local slot = slots[i];
		slots[i] = slots[j];
		slots[j] = slot;
	}
	for ( local i = 0; i < count; i++ )
		Targets_t.push({
			baseX = slots[i][0] + RandomFloat( -20.0, 20.0 ),
			baseY = slots[i][1] + RandomFloat( -20.0, 20.0 ),
			phase = RandomFloat( 0.0, 6.283185 ),
			amp = RandomFloat( 30.0, 50.0 + Stage * 5.0 ),
			x = 0.0, y = 0.0, captured = false
		});
}

function UpdateTargets()
{
	local now = Time();
	local speedMultiplier = 3.0 + Stage * LOCK_SPEED_INCREASE_PER_STAGE;
	for ( local i = 0; i < Targets_t.len(); i++ )
	{
		local t = Targets_t[i];
		t.x = t.baseX + sin( now * 0.38 * speedMultiplier + t.phase ) * t.amp;
		t.y = t.baseY + cos( now * 0.31 * speedMultiplier + t.phase ) * t.amp;
	}
}

function CapturedCount()
{
	local count = 0;
	for ( local i = 0; i < Targets_t.len(); i++ ) if ( Targets_t[i].captured ) count++;
	return count;
}

function SetState()
{
	local targets = "";
	for ( local i = 0; i < Targets_t.len(); i++ )
	{
		if ( i > 0 ) targets += ";";
		local t = Targets_t[i];
		targets += t.x.tointeger().tostring() + "," + t.y.tointeger().tostring() + "," + ( t.captured ? "1" : "0" );
	}
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + CapturedCount().tostring() + "|" + targets );
	NetProps.SetPropFloat( self, "m_flHackProgress", Phase == "complete" ? 1.0 : ( Stage + CapturedCount().tofloat() / Targets_t.len() ) / 3.0 );
}

function StartGame()
{
	Phase = "running";
	Stage = 0;
	LoadStage();
	LastTick = Time();
	UpdateTargets();
	SetState();
}

function Think()
{
	if ( Phase == "running" )
	{
		UpdateTargets();
		SetState();
	}
	return 0;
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
	if ( Phase != "running" || nInput < INPUT_CAPTURE || nInput >= INPUT_CAPTURE + 1000000 ) return;
	local packed = nInput - INPUT_CAPTURE;
	local x = ( packed / 1000 ).tointeger(), y = packed % 1000;
	for ( local i = 0; i < Targets_t.len(); i++ )
	{
		local t = Targets_t[i];
		local dx = x - t.x, dy = y - t.y;
		if ( !t.captured && dx * dx + dy * dy <= 48.0 * 48.0 )
		{
			t.captured = true;
			if ( CapturedCount() >= Targets_t.len() )
			{
				Stage++;
				if ( Stage >= 3 )
				{
					Phase = "complete";
					Stage = 2;
					NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
					EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
				}
				else LoadStage();
			}
			UpdateTargets();
			SetState();
			return;
		}
	}
}

LoadStage();
UpdateTargets();
SetState();
AddThinkToEnt( self, "Think" );
