const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_ASSIGN = 2048;

CASE_COUNTS <- [ 3, 4, 6 ];
SYMPTOM_POOLS <- [
	[ 0, 1, 6, 7 ],
	[ 2, 3, 5, 10 ],
	[ 4, 8, 9, 11 ]
];
symptomNames <- [ "BLEEDING", "FRACTURE", "FEVER", "COUGH", "TOXIN", "RASH", "BURN", "SHOCK", "LOW O2", "CHEMICAL", "NAUSEA", "EXPOSURE" ];
bayNames <- [ "TRAUMA", "INFECTION", "TOXICOLOGY" ];
bayCaps <- [ 2, 2, 2 ];

Phase <- "running";
Stage <- 0;
Cases_t <- [];
BayCounts_t <- [ 0, 0, 0 ];
Feedback <- -1;

function ShuffleArray(values)
{
	for ( local i = values.len() - 1; i > 0; i-- )
	{
		local j = RandomInt( 0, i );
		local value = values[i];
		values[i] = values[j];
		values[j] = value;
	}
}

function LoadStage()
{
	Cases_t = [];
	BayCounts_t = [ 0, 0, 0 ];
	local count = CASE_COUNTS[Stage];
	local baySlots = [ 0, 0, 1, 1, 2, 2 ];
	local acuities = [];
	ShuffleArray( baySlots );
	for ( local i = 1; i <= count; i++ ) acuities.push( i );
	ShuffleArray( acuities );

	local symptomPairs = [ [], [], [] ];
	for ( local bay = 0; bay < SYMPTOM_POOLS.len(); bay++ )
	{
		local pool = SYMPTOM_POOLS[bay];
		for ( local i = 0; i < pool.len(); i++ )
			for ( local j = i + 1; j < pool.len(); j++ )
				symptomPairs[bay].push([ pool[i], pool[j] ]);
		ShuffleArray( symptomPairs[bay] );
	}

	local pairIndexes = [ 0, 0, 0 ];
	for ( local i = 0; i < count; i++ )
	{
		local bay = baySlots[i];
		local pair = symptomPairs[bay][pairIndexes[bay]];
		pairIndexes[bay]++;
		Cases_t.push({
			symptomA = pair[0],
			symptomB = pair[1],
			acuity = acuities[i],
			bay = bay,
			assigned = false
		});
	}
	ShuffleArray( Cases_t );
}

function AllAssigned()
{
	for ( local i = 0; i < Cases_t.len(); i++ ) if ( !Cases_t[i].assigned ) return false;
	return true;
}

function HighestUnassignedAcuity()
{
	local highest = -1;
	for ( local i = 0; i < Cases_t.len(); i++ )
		if ( !Cases_t[i].assigned && Cases_t[i].acuity > highest ) highest = Cases_t[i].acuity;
	return highest;
}

function SetState()
{
	local cases = "";
	for ( local i = 0; i < Cases_t.len(); i++ )
	{
		if ( i > 0 ) cases += ";";
		local c = Cases_t[i];
		cases += ( c.assigned ? "1" : "0" ) + "," + c.symptomA.tostring() + "," +
			c.symptomB.tostring() + "," + c.acuity.tostring();
	}
	self.SetString( 0, Phase + "|" + Stage.tostring() + "|" + BayCounts_t[0].tostring() + "," +
		BayCounts_t[1].tostring() + "," + BayCounts_t[2].tostring() + "|" + Feedback.tostring() + "|" + cases );
	local assigned = 0;
	for ( local i = 0; i < Cases_t.len(); i++ ) if ( Cases_t[i].assigned ) assigned++;
	NetProps.SetPropFloat( self, "m_flHackProgress", Phase == "complete" ? 1.0 : ( Stage + assigned.tofloat() / Cases_t.len() ) / 3.0 );
}

function Input( nInput )
{
	if ( nInput == INPUT_RESET )
	{
		if ( Phase == "complete" ) return;
		Phase = "running";
		Stage = 0;
		Feedback = -1;
		LoadStage();
		SetState();
		return;
	}
	if ( nInput == INPUT_START )
	{
		if ( Phase == "standby" ) Phase = "running";
		SetState();
		return;
	}
	if ( Phase != "running" || nInput < INPUT_ASSIGN || nInput >= INPUT_ASSIGN + 100 ) return;
	local packed = nInput - INPUT_ASSIGN;
	local caseIdx = ( packed / 10 ).tointeger(), bay = packed % 10;
	if ( caseIdx < 0 || caseIdx >= Cases_t.len() || bay < 0 || bay >= bayNames.len() || Cases_t[caseIdx].assigned ) return;
	local c = Cases_t[caseIdx];
	if ( c.acuity != HighestUnassignedAcuity() )
		Feedback = caseIdx + 100;
	else if ( c.bay != bay || BayCounts_t[bay] >= bayCaps[bay] )
		Feedback = caseIdx;
	else
	{
		c.assigned = true;
		BayCounts_t[bay]++;
		Feedback = -1;
	}
	if ( AllAssigned() )
	{
		if ( Stage + 1 >= CASE_COUNTS.len() )
		{
			Phase = "complete";
			NetProps.SetPropFloat( self, "m_flHackProgress", 1.0 );
			EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
		}
		else { Stage++; LoadStage(); }
	}
	SetState();
}

LoadStage();
SetState();
