const DIFFICULTY = 2;
const INPUT_START = 1;
const INPUT_SELECT = 10000;
const INPUT_ALLOW = 20000;
const INPUT_TERMINATE = 30000;
const LANE_COUNT = 4;
const WAVE_TOTAL = 20;
const WAVE_MALICIOUS = 8;
const SPAWN_INTERVAL = 0.30;
const PROC_SPEED = 900.0;
const TARGET_CONTAINED = 8;
const PROC_SPAWN_X = 94.0;
const PROC_W = 260.0;
const PROC_DESPAWN_X = 1220.0;

SigGreen_t <- [ "VERIFIED", "SIGNED", "TRUSTED" ];
SigRed_t <- [ "UNSIGNED", "INVALID", "REVOKED", "EXPIRED" ];
OrigGreen_t <- [ "LOCAL", "INTERNAL", "TRUSTED" ];
OrigRed_t <- [ "EXTERNAL", "UNKNOWN", "SUSPECT" ];
PrivGreen_t <- [ "USER", "SVC", "ADMIN" ];
PrivRed_t <- [ "ROOT", "KERNEL", "SYS_ADMIN" ];
MemGreen_t <- [ "NOMINAL", "LOW", "STABLE" ];
MemRed_t <- [ "ELEVATED", "ANOMALOUS", "CORRUPTED" ];
Name_t <- [
	"AUTH_SERVICE", "DB_INDEX", "NET_STACK", "FILE_CACHE",
	"SENSOR_POLL", "MEM_MGR", "LOG_WRITER", "TASK_SCHED",
	"POWER_MON", "SYS_PATCH", "TLS_HANDSHAKE", "SEG_HANDLER",
	"CRYPTO_KEYMGR", "DNS_RESOLVER", "GPU_QUEUE"
];
Dest_t <- [
	"SECTOR_DB", "AUTH_CORE", "MEMORY_BANK", "DATA_VAULT",
	"NET_IFACE", "GPU_QUEUE", "LOG_ARCHIVE", "CRYPTO_STORE"
];

Phase <- "standby";
Procs_t <- [];
SpawnQueue_t <- [];
NextSpawnIdx <- 0;
NextSpawnTime <- 0.0;
NextProcID <- 1;
Contained <- 0;
FalsePositives <- 0;
SelectedID <- -1;
LastTickTime <- Time();

function PickRandom( values ) { return values[ RandomInt( 0, values.len() - 1 ) ]; }

function GenerateProcess( malicious )
{
	local flags = [ false, false, false, false ];
	if ( NextProcID >= 10000 ) NextProcID = 1;
	local id = NextProcID;
	NextProcID++;
	if ( malicious )
	{
		local first = RandomInt( 0, 1 );
		flags[first] = true;
		local extra = RandomInt( 1, 2 );
		local pool = [];
		for ( local i = 0; i < 4; i++ )
			if ( !flags[i] ) pool.push( i );
		for ( local k = 0; k < extra && pool.len() > 0; k++ )
		{
			local pick = RandomInt( 0, pool.len() - 1 );
			flags[pool[pick]] = true;
			pool.remove( pick );
		}
	}
	else if ( DIFFICULTY == 2 && RandomInt( 0, 1 ) == 1 )
		flags[RandomInt( 0, 3 )] = true;

	local nameIndex = RandomInt( 0, Name_t.len() - 1 );
	local destinationIndex = RandomInt( 0, Dest_t.len() - 1 );
	local sigValues = flags[0] ? SigRed_t : SigGreen_t;
	local origValues = flags[1] ? OrigRed_t : OrigGreen_t;
	local privValues = flags[2] ? PrivRed_t : PrivGreen_t;
	local memValues = flags[3] ? MemRed_t : MemGreen_t;
	local sigIndex = RandomInt( 0, sigValues.len() - 1 );
	local origIndex = RandomInt( 0, origValues.len() - 1 );
	local privIndex = RandomInt( 0, privValues.len() - 1 );
	local memIndex = RandomInt( 0, memValues.len() - 1 );
	local proc = {
		id = id,
		pid = RandomInt( 1000, 9999 ),
		name = Name_t[nameIndex],
		destination = Dest_t[destinationIndex],
		sig = sigValues[sigIndex],
		orig = origValues[origIndex],
		priv = privValues[privIndex],
		mem = memValues[memIndex],
		nameIndex = nameIndex,
		destinationIndex = destinationIndex,
		sigIndex = sigIndex,
		origIndex = origIndex,
		privIndex = privIndex,
		memIndex = memIndex,
		sigFlag = flags[0], origFlag = flags[1], privFlag = flags[2], memFlag = flags[3],
		isMalicious = malicious, lane = 0, x = PROC_SPAWN_X, state = "queued"
	};
	return proc;
}

function PopulateSpawnQueue()
{
	SpawnQueue_t = [];
	for ( local i = 0; i < WAVE_TOTAL; i++ )
		SpawnQueue_t.push( GenerateProcess( i < WAVE_MALICIOUS ) );
	for ( local i = SpawnQueue_t.len() - 1; i > 0; i-- )
	{
		local j = RandomInt( 0, i );
		local temp = SpawnQueue_t[i];
		SpawnQueue_t[i] = SpawnQueue_t[j];
		SpawnQueue_t[j] = temp;
	}
	NextSpawnIdx = 0;
	NextSpawnTime = Time() + 0.8;
}

function StartRun()
{
	Procs_t = [];
	Contained = 0;
	FalsePositives = 0;
	SelectedID = -1;
	PopulateSpawnQueue();
	LastTickTime = Time();
	Phase = "running";
}

function FindFreeLane()
{
	local free = [];
	for ( local lane = 0; lane < LANE_COUNT; lane++ )
	{
		local clear = true;
		for ( local i = 0; i < Procs_t.len(); i++ )
		{
			local proc = Procs_t[i];
			if ( proc.lane == lane && proc.x < PROC_SPAWN_X + PROC_W + 50.0 )
			{
				clear = false;
				break;
			}
		}
		if ( clear ) free.push( lane );
	}
	return free;
}

function ActiveCount() { return Procs_t.len(); }

function UpdateProcesses( dt )
{
	local now = Time();
	if ( NextSpawnIdx < SpawnQueue_t.len() && now >= NextSpawnTime )
	{
		local free = FindFreeLane();
		if ( free.len() > 0 )
		{
			local proc = SpawnQueue_t[NextSpawnIdx];
			proc.lane = free[RandomInt( 0, free.len() - 1 )];
			proc.x = PROC_SPAWN_X;
			proc.state = "alive";
			Procs_t.push( proc );
			NextSpawnIdx++;
			NextSpawnTime = now + SPAWN_INTERVAL;
		}
	}

	local keep = [];
	for ( local i = 0; i < Procs_t.len(); i++ )
	{
		local proc = Procs_t[i];
		if ( proc.id != SelectedID )
			proc.x += PROC_SPEED * dt;
		if ( proc.x < PROC_DESPAWN_X )
			keep.push( proc );
		else if ( proc.id == SelectedID )
			SelectedID = -1;
	}
	Procs_t = keep;
	if ( NextSpawnIdx >= SpawnQueue_t.len() && Procs_t.len() == 0 )
		PopulateSpawnQueue();
}

function FindProc( id )
{
	for ( local i = 0; i < Procs_t.len(); i++ )
		if ( Procs_t[i].id == id ) return i;
	return -1;
}

function SetState()
{
	local procData = "";
	for ( local i = 0; i < Procs_t.len(); i++ )
	{
		local proc = Procs_t[i];
		if ( i > 0 ) procData += ";";
		local flags = ( proc.sigFlag ? 1 : 0 ) | ( proc.origFlag ? 2 : 0 ) |
			( proc.privFlag ? 4 : 0 ) | ( proc.memFlag ? 8 : 0 );
		local attributes = proc.sigIndex * 64 + proc.origIndex * 16 +
			proc.privIndex * 4 + proc.memIndex;
		procData += proc.id.tostring() + "," + proc.pid.tostring() + "," +
			proc.nameIndex.tostring() + "," + proc.destinationIndex.tostring() + "," +
			proc.lane.tostring() + "," + ( proc.x * 10.0 ).tointeger().tostring() + "," +
			flags.tostring() + "," + attributes.tostring();
	}
	if ( procData == "" ) procData = "-";
	self.SetString( 0, Phase + "|" + Contained.tostring() + "|" + FalsePositives.tostring() +
		"|" + SelectedID.tostring() + "|" + procData );
	NetProps.SetPropFloat( self, "m_flHackProgress", Contained.tofloat() / TARGET_CONTAINED );
}

function Think()
{
	local now = Time();
	local dt = now - LastTickTime;
	if ( dt < 0.0 ) dt = 0.0;
	if ( dt > 0.15 ) dt = 0.15;
	LastTickTime = now;
	if ( Phase == "running" )
	{
		UpdateProcesses( dt );
		if ( Contained >= TARGET_CONTAINED )
		{
			Phase = "complete";
			SelectedID = -1;
			NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
			EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
		}
	}
	SetState();
	return 0;
}

function Input( nInput )
{
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" ) StartRun();
		SetState();
		return;
	}
	if ( Phase != "running" ) return;
	if ( nInput > INPUT_SELECT && nInput < INPUT_ALLOW )
	{
		local id = nInput - INPUT_SELECT;
		if ( FindProc( id ) >= 0 )
			SelectedID = SelectedID == id ? -1 : id;
	}
	else if ( nInput > INPUT_ALLOW && nInput < INPUT_TERMINATE )
	{
		local id = nInput - INPUT_ALLOW;
		if ( id == SelectedID && FindProc( id ) >= 0 )
			SelectedID = -1;
	}
	else if ( nInput > INPUT_TERMINATE && nInput < INPUT_TERMINATE + 10000 )
	{
		local id = nInput - INPUT_TERMINATE;
		local idx = FindProc( id );
		if ( id == SelectedID && idx >= 0 )
		{
			if ( Procs_t[idx].isMalicious ) Contained++;
			else FalsePositives++;
			Procs_t.remove( idx );
			SelectedID = -1;
		}
	}
	if ( Contained >= TARGET_CONTAINED )
	{
		Phase = "complete";
		SelectedID = -1;
		NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
		EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
	}
	SetState();
}

SetState();
AddThinkToEnt( self, "Think" );
