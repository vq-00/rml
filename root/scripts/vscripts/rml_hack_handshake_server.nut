const TRANSMIT_TIME = 2.5;
const VERIFY_TIME = 1.5;
const SEQ_LENGTH = 5;
const SYMBOL_COUNT = 8;

const INPUT_START = 1;
const INPUT_SYMBOL = 256;

Phase <- "standby";
Sequence_t <- [];
Entered_t <- [];
PhaseStartTime <- 0.0;

function GenerateSequence()
{
	Sequence_t = [];
	for ( local i = 0; i < SEQ_LENGTH; i++ )
		Sequence_t.push( RandomInt( 0, SYMBOL_COUNT - 1 ) );
}

function BuildListString( values )
{
	if ( values.len() == 0 ) return "-";
	local result = "";
	for ( local i = 0; i < values.len(); i++ )
	{
		if ( i > 0 ) result += ",";
		result += values[i].tostring();
	}
	return result;
}

function SetState()
{
	self.SetString( 0, Phase + "|" + BuildListString( Sequence_t ) + "|" + BuildListString( Entered_t ) );
}

function StartRound()
{
	GenerateSequence();
	Entered_t = [];
	PhaseStartTime = Time();
	Phase = "transmit";
	self.SetHackProgress( 0.0 );
}

function Think()
{
	local now = Time();
	if ( Phase == "transmit" && now - PhaseStartTime >= TRANSMIT_TIME )
	{
		Phase = "recall";
		PhaseStartTime = now;
		SetState();
	}
	else if ( Phase == "verify_ok" && now - PhaseStartTime >= VERIFY_TIME )
	{
		Phase = "complete";
		self.SetHackProgress( 1.0 );
		SetState();
	}
	else if ( Phase == "verify_bad" && now - PhaseStartTime >= VERIFY_TIME )
	{
		StartRound();
		SetState();
	}
	return 0.05;
}

function Input( nInput )
{
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" )
		{
			StartRound();
			SetState();
		}
		return;
	}

	if ( Phase != "recall" || nInput < INPUT_SYMBOL || nInput >= INPUT_SYMBOL + SYMBOL_COUNT )
		return;

	if ( Entered_t.len() >= SEQ_LENGTH )
		return;
	Entered_t.push( nInput - INPUT_SYMBOL );
	self.SetHackProgress( Entered_t.len().tofloat() / SEQ_LENGTH );

	if ( Entered_t.len() == SEQ_LENGTH )
	{
		local correct = true;
		for ( local i = 0; i < SEQ_LENGTH; i++ )
			if ( Entered_t[i] != Sequence_t[i] ) { correct = false; break; }
		Phase = correct ? "verify_ok" : "verify_bad";
		PhaseStartTime = Time();
	}
	SetState();
}

GenerateSequence();
self.SetHackProgress( 0.0 );
SetState();
AddThinkToEnt( self, "Think" );
