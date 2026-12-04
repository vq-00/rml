// Operation codes -- values must match the display order in OP_NAMES
const OP_SHIFT_L = 0;
const OP_SHIFT_R = 1;
const OP_INVERT  = 2;
const OP_ROT_L   = 3;
const OP_ROT_R   = 4;
const OP_REVERSE = 5;

const INPUT_RESET   = 1024;
const INPUT_APPLYOP = 2048;
const INPUT_TOGGLEBIT = 4096;

const BIT_COUNT = 16;
const SOLUTION_LEN = 5;

bComplete <- false;
Target_t <- [];
Start_t <- [];
Current_t <- [];

function GeneratePuzzle()
{
	local tries = 0;
	while ( tries < 80 )
	{
		tries++;

		// 1. Random target.
		local target = [];
		for ( local i = 0; i < BIT_COUNT; i++ ) target.push( RandomInt( 0, 1 ) );

		// 2. Random solution built from bijective ops only.
		local bijective = [ OP_ROT_L, OP_ROT_R, OP_INVERT, OP_REVERSE ];
		local solution = [];
		for ( local i = 0; i < SOLUTION_LEN; i++ )
			solution.push( bijective[ RandomInt( 0, bijective.len()-1 ) ] );

		// 3. Work backwards from target applying inverses.
		local start = [];
		for ( local i = 0; i < BIT_COUNT; i++ ) start.push( target[i] );

		for ( local i = solution.len() - 1; i >= 0; i-- )
		{
			local op = solution[i];
			if ( op == OP_ROT_L )      start = ApplyOp( start, OP_ROT_R );
			else if ( op == OP_ROT_R ) start = ApplyOp( start, OP_ROT_L );
			else                       start = ApplyOp( start, op );
		}

		if ( SequencesEqualPercentage( start, target ) >= 0.99 ) continue;

		Target_t = target;
		Start_t = start;
		Current_t = clone Start_t;
		
		return;
	}

	// Fallback: near-impossible to hit.
	Target_t = [];
	for ( local i = 0; i < BIT_COUNT; i++ ) Target_t.push( RandomInt( 0, 1 ) );
	Start_t = OpInvert( Target_t );
	Current_t = clone Start_t;
}

function OpShiftL( seq )
{
	local n = seq.len();
	local out = [];
	for ( local i = 1; i < n; i++ ) out.push( seq[i] );
	out.push( 0 );
	return out;
}
function OpShiftR( seq )
{
	local n = seq.len();
	local out = [ 0 ];
	for ( local i = 0; i < n-1; i++ ) out.push( seq[i] );
	return out;
}
function OpRotL( seq )
{
	local n = seq.len();
	local out = [];
	for ( local i = 1; i < n; i++ ) out.push( seq[i] );
	out.push( seq[0] );
	return out;
}
function OpRotR( seq )
{
	local n = seq.len();
	local out = [ seq[n-1] ];
	for ( local i = 0; i < n-1; i++ ) out.push( seq[i] );
	return out;
}
function OpInvert( seq )
{
	local out = [];
	for ( local i = 0; i < seq.len(); i++ ) out.push( 1 - seq[i] );
	return out;
}
function OpReverse( seq )
{
	local n = seq.len();
	local out = [];
	for ( local i = 0; i < n; i++ ) out.push( seq[n-1-i] );
	return out;
}

function ApplyOp( seq, op )
{
	if ( op == OP_SHIFT_L ) return OpShiftL( seq );
	if ( op == OP_SHIFT_R ) return OpShiftR( seq );
	if ( op == OP_INVERT )  return OpInvert( seq );
	if ( op == OP_ROT_L )   return OpRotL( seq );
	if ( op == OP_ROT_R )   return OpRotR( seq );
	if ( op == OP_REVERSE ) return OpReverse( seq );
	return seq;
}

function ToggleBit( seq, idx )
{
	local out = [];
	for ( local i = 0; i < seq.len(); i++ ) out.push( seq[i] );
	out[idx] = 1 - out[idx];
	return out;
}

function SequencesEqualPercentage( a, b )
{
	if ( a.len() != b.len() ) 
		return 0.0;
	
	local fPercentage = 0.0;
	local fPercentagePerBit = 1.0 / a.len();
	
	for ( local i = 0; i < a.len(); i++ )
		if ( a[i] == b[i] )
			fPercentage += fPercentagePerBit;
		
	return fPercentage;
}

function SetState()
{
	local str = bComplete.tointeger().tostring() + "|";
	for ( local i = 0; i < Target_t.len(); i++ )
		str += Target_t[i].tostring();
		
	str += "|";
	
	for ( local i = 0; i < Current_t.len(); i++ )
		str += Current_t[i].tostring();

	self.SetString( 0, str );
}

function ReadState()
{
	local str = self.GetString(0);
	
	local Data_t = split( str, "|" );
	bComplete <- Data_t[0].tointeger();
	
	Target_t <- [];
	for ( local i = 0; i < Data_t[1].len(); i++ )
		Target_t.push( Data_t[1].tointeger() );
	
	Current_t <- [];
	for ( local i = 0; i < Data_t[2].len(); i++ )
		Current_t.push( Data_t[2].tointeger() );
}

function Input( nInput )
{
	if ( bComplete )
		return;
		
	if ( nInput & INPUT_RESET )
		Current_t <- clone Start_t;
	else if ( nInput & INPUT_APPLYOP )
		Current_t <- ApplyOp( Current_t, nInput - INPUT_APPLYOP );
	else if ( nInput & INPUT_TOGGLEBIT )
		Current_t <- ToggleBit( Current_t, nInput - INPUT_TOGGLEBIT );
	
	local fPercentage = SequencesEqualPercentage( Target_t, Current_t );
	if ( fPercentage >= 0.99 )
	{
		bComplete <- true;
		//self.HackCompleted();	// todo artificially count it as completed in the objective to keep the end screen
	}
	
	SetState();
	
	self.SetHackProgress( fPercentage );
}


GeneratePuzzle();
SetState();