const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_BOND = 2048;

STAGE_ATOM_COUNTS <- [ 3, 4, 5 ];
ATOM_MAX_VALENCES <- [ 1, 4, 2, 3, 2 ];
stageValences <- [];

Phase <- "running";
Stage <- 0;
Bonds_t <- [];

function GeneratePuzzle()
{
	local previousValences = stageValences, generatedValences = [];
	for ( local stage = 0; stage < STAGE_ATOM_COUNTS.len(); stage++ )
	{
		local atomCount = STAGE_ATOM_COUNTS[stage];
		local valences = [], valid = false;
		while ( !valid )
		{
			valences = [];
			for ( local atom = 0; atom < atomCount; atom++ ) valences.push( 1 );
			for ( local i = 0; i < atomCount - 2; i++ )
				valences[RandomInt( 0, atomCount - 1 )]++;
			valid = true;
			for ( local atom = 0; atom < atomCount; atom++ )
				if ( valences[atom] > ATOM_MAX_VALENCES[atom] ) valid = false;
			if ( valid && stage < previousValences.len() &&
				valences.len() == previousValences[stage].len() )
			{
				local same = true;
				for ( local atom = 0; atom < atomCount; atom++ )
					if ( valences[atom] != previousValences[stage][atom] ) same = false;
				if ( same ) valid = false;
			}
		}
		generatedValences.push( valences );
	}
	stageValences = generatedValences;
}

function Degree( atom )
{
	local count = 0;
	for ( local i = 0; i < Bonds_t.len(); i++ )
		if ( Bonds_t[i][0] == atom || Bonds_t[i][1] == atom ) count++;
	return count;
}

function BondExists( a, b )
{
	for ( local i = 0; i < Bonds_t.len(); i++ )
		if ( ( Bonds_t[i][0] == a && Bonds_t[i][1] == b ) || ( Bonds_t[i][0] == b && Bonds_t[i][1] == a ) ) return i;
	return -1;
}

function IsConnected()
{
	local count = stageValences[Stage].len();
	local seen = [];
	for ( local i = 0; i < count; i++ ) seen.push(false);
	local queue = [ 0 ];
	seen[0] = true;
	for ( local q = 0; q < queue.len(); q++ )
		for ( local i = 0; i < Bonds_t.len(); i++ )
		{
			local next = -1;
			if ( Bonds_t[i][0] == queue[q] ) next = Bonds_t[i][1];
			else if ( Bonds_t[i][1] == queue[q] ) next = Bonds_t[i][0];
			if ( next >= 0 && !seen[next] ) { seen[next] = true; queue.push(next); }
		}
	for ( local i = 0; i < count; i++ ) if ( !seen[i] ) return false;
	return true;
}

function IsSolved()
{
	for ( local i = 0; i < stageValences[Stage].len(); i++ )
		if ( Degree(i) != stageValences[Stage][i] ) return false;
	return IsConnected();
}

function SetState()
{
	local valences = "", bonds = "";
	for ( local i = 0; i < stageValences[Stage].len(); i++ )
	{
		if ( i > 0 ) valences += ",";
		valences += stageValences[Stage][i].tostring();
	}
	for ( local i = 0; i < Bonds_t.len(); i++ )
	{
		if ( i > 0 ) bonds += ";";
		bonds += Bonds_t[i][0].tostring() + "," + Bonds_t[i][1].tostring();
	}
	if ( bonds == "" ) bonds = "-";
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + valences + "|" + bonds );
	local satisfied = 0;
	for ( local i = 0; i < stageValences[Stage].len(); i++ )
		if ( Degree(i) == stageValences[Stage][i] ) satisfied++;
	NetProps.SetPropFloat( self, "m_flHackProgress", Phase == "complete" ? 1.0 :  ( ( Stage + satisfied.tofloat() / stageValences[Stage].len() ) / 3.0 ) / 3.0 );
	
}

function Input( nInput )
{
	if ( nInput == INPUT_RESET )
	{
		if ( Phase == "complete" ) return;
		Phase = "running";
		Stage = 0;
		Bonds_t = [];
		GeneratePuzzle();
		SetState();
		return;
	}
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" ) Phase = "running";
		SetState();
		return;
	}
	if ( Phase != "running" || nInput < INPUT_BOND || nInput >= INPUT_BOND + 100 ) return;
	local packed = nInput - INPUT_BOND;
	local a = ( packed / 10 ).tointeger(), b = packed % 10;
	if ( a < 0 || b < 0 || a >= stageValences[Stage].len() || b >= stageValences[Stage].len() || a == b ) return;
	local existing = BondExists(a,b);
	if ( existing >= 0 ) Bonds_t.remove(existing);
	else if ( Degree(a) < stageValences[Stage][a] && Degree(b) < stageValences[Stage][b] )
		Bonds_t.push([a,b]);
	else return;

	if ( IsSolved() )
	{
		if ( Stage + 1 >= stageValences.len() )
		{
			Phase = "complete";
			NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
			EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
		}
		else { Stage++; Bonds_t = []; }
	}
	SetState();
}

GeneratePuzzle();
SetState();
