const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_ASSIGN = 2048;

caseStages <- [
	[ [4,5,1,2], [0,1,3,0], [2,3,2,1] ],
	[ [2,3,2,1], [0,1,4,0], [4,5,1,2], [6,7,3,0] ],
	[ [4,5,3,2], [0,1,5,0], [8,9,2,2], [2,3,4,1], [6,7,2,0], [2,11,1,1] ]
];
symptomNames <- [ "BLEEDING", "FRACTURE", "FEVER", "COUGH", "TOXIN", "RASH", "BURN", "SHOCK", "LOW O2", "CHEMICAL", "NAUSEA", "EXPOSURE" ];
bayNames <- [ "TRAUMA", "INFECTION", "TOXICOLOGY" ];
bayCaps <- [ 2, 2, 2 ];

Phase <- "running";
Stage <- 0;
Cases_t <- [];
BayCounts_t <- [ 0, 0, 0 ];
Feedback <- -1;

function LoadStage()
{
	Cases_t = [];
	BayCounts_t = [ 0, 0, 0 ];
	for ( local i = 0; i < caseStages[Stage].len(); i++ )
	{
		local c = caseStages[Stage][i];
		Cases_t.push({ symptomA = c[0], symptomB = c[1], acuity = c[2], bay = c[3], assigned = false });
	}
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
	self.SetHackProgress( Phase == "complete" ? 1.0 : ( Stage + assigned.tofloat() / Cases_t.len() ) / 3.0 );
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
		if ( Stage + 1 >= caseStages.len() )
		{
			Phase = "complete";
			self.SetHackProgress( 1.0 );
			EntFireByHandle( hCompArea, "FireUser2", "", 0.0, null, null );
		}
		else { Stage++; LoadStage(); }
	}
	SetState();
}

LoadStage();
SetState();
