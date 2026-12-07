FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");
const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_ASSIGN = 2048;
const RESET_BTN_X = 1425.0;
const RESET_BTN_Y = 30.0;
const RESET_BTN_W = 105.0;
const RESET_BTN_H = 40.0;
COLOR_WARN_GREEN    <- [  83, 220, 150, 255 ];
COLOR_HEADER_TEXT   <- [ 104, 241, 220, 255 ];
COLOR_HEADER_STATUS <- [ 120, 180, 184, 255 ];
SYMPTOM_NAMES <- ["BLEEDING", "FRACTURE", "FEVER", "COUGH", "TOXIN", "RASH", "BURN", "SHOCK", "LOW O2", "CHEMICAL", "NAUSEA", "EXPOSURE"];
BAY_NAMES <- ["TRAUMA", "INFECTION", "TOXICOLOGY"];
Phase <- "standby";
Stage <- 0;
BayPatientCounts_t <- [0, 0, 0];
Feedback <- -1;
TriageCases_t <- [];
SelectedCase <- -1;
bSentStart <- false;
bLeftMouseDown <- false;
bHoverReset <- false;

function DesignX(v) {
	return v * ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0 / 1600.0;
}

function DesignY(v) {
	return v * ScreenHeight().tofloat() * 0.65 / 900.0;
}

function PaintColorRect(x0, y0, x1, y1, c) {
	self.PaintRectangle(DesignX(x0), DesignY(y0), DesignX(x1), DesignY(y1), c[0], c[1], c[2], c[3]);
}

function PaintColorText(x, y, c, s) {
	self.PaintText(DesignX(x), DesignY(y), c[0], c[1], c[2], c[3], FONT_DEFAULTLARGE, s);
}

function PaintSmallText(x, y, c, s) {
	self.PaintText(DesignX(x), DesignY(y), c[0], c[1], c[2], c[3], FONT_SMALL, s);
}

function PaintResetButton() {
	local disabled = Phase == "complete";
	local bg = disabled ? [28, 32, 35, 255] : (bHoverReset ? [140, 55, 55, 255] : [75, 30, 30, 255]);
	local border = disabled ? [90, 100, 105, 255] : (bHoverReset ? [240, 100, 90, 255] : [190, 75, 70, 255]);
	local text = disabled ? [135, 145, 150, 255] : [255, 215, 215, 255];
	PaintColorRect(RESET_BTN_X, RESET_BTN_Y, RESET_BTN_X + RESET_BTN_W, RESET_BTN_Y + RESET_BTN_H, bg);
	PaintColorRect(RESET_BTN_X, RESET_BTN_Y, RESET_BTN_X + RESET_BTN_W, RESET_BTN_Y + 2, border);
	PaintColorRect(RESET_BTN_X, RESET_BTN_Y + RESET_BTN_H - 2, RESET_BTN_X + RESET_BTN_W, RESET_BTN_Y + RESET_BTN_H, border);
	PaintColorRect(RESET_BTN_X, RESET_BTN_Y, RESET_BTN_X + 2, RESET_BTN_Y + RESET_BTN_H, border);
	PaintColorRect(RESET_BTN_X + RESET_BTN_W - 2, RESET_BTN_Y, RESET_BTN_X + RESET_BTN_W, RESET_BTN_Y + RESET_BTN_H, border);
	PaintSmallText(RESET_BTN_X + 8, RESET_BTN_Y + 12, text, "RESET");
}

function IsResetButton(x, y) {
	return x >= RESET_BTN_X && x <= RESET_BTN_X + RESET_BTN_W &&
		y >= RESET_BTN_Y && y <= RESET_BTN_Y + RESET_BTN_H;
}

function UpdateFromServer() {
	local p = self.GetString(0);
	if (p == "") return;
	local f = split(p, "|");
	if (f.len() < 5) return;
	Phase = f[0];
	Stage = f[1].tointeger();
	BayPatientCounts_t = [];
	local bc = split(f[2], ",");
	for (local i = 0; i < bc.len(); i++)BayPatientCounts_t.push(bc[i].tointeger());
	Feedback = f[3].tointeger();
	TriageCases_t = [];
	if (f[4] != "") {
		local cs = split(f[4], ";");
		for (local i = 0; i < cs.len(); i++) {
			local v = split(cs[i], ",");
			if (v.len() == 4) TriageCases_t.push({assigned = v[0].tointeger() == 1, symA = v[1].tointeger(), symB = v[2].tointeger(), acuity = v[3].tointeger()});
		}
	}
	if (Phase != "standby") bSentStart = true;
	if (SelectedCase >= TriageCases_t.len()) SelectedCase = -1;
}

COLOR_BG_SHADOW <- [0, 0, 0, 155];
COLOR_BG_FRAME <- [5, 13, 21, 255];
COLOR_BG_BEZEL <- [20, 57, 65, 230];
COLOR_BG_SCREEN <- [4, 12, 20, 255];
COLOR_BG_EDGE <- [61, 163, 157, 180];
COLOR_BG_BOTTOM <- [18, 55, 67, 230];
COLOR_BG_SIDE <- [34, 102, 111, 180];
COLOR_BG_GRID <- [18, 42, 52, 80];
COLOR_BG_GRID_FAINT <- [18, 42, 52, 55];
COLOR_BG_SWEEP <- [73, 184, 176, 32];
COLOR_PANEL_BG <- [5, 13, 21, 245];
COLOR_PANEL_BORDER <- [61, 163, 157, 200];

function PaintBackground() {
	local w = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0, h = ScreenHeight().tofloat() * 0.65;
	self.PaintRectangle(0, 0, w, h, 4, 12, 19, 250);
	PaintColorRect(-16, 8, 1616, 912, COLOR_BG_SHADOW);
	PaintColorRect(-8, 0, 1608, 900, COLOR_BG_FRAME);
	PaintColorRect(-4, 4, 1604, 896, COLOR_BG_BEZEL);
	PaintColorRect(0, 8, 1600, 892, COLOR_BG_SCREEN);
	PaintColorRect(0, 8, 1600, 12, COLOR_BG_EDGE);
	PaintColorRect(0, 888, 1600, 892, COLOR_BG_BOTTOM);
	PaintColorRect(0, 12, 5, 888, COLOR_BG_SIDE);
	PaintColorRect(1595, 12, 1600, 888, COLOR_BG_SIDE);
	for (local x = 80; x <= 1520; x += 80)PaintColorRect(x, 84, x + 1, 836, COLOR_BG_GRID);
	for (local y = 84; y <= 836; y += 27)PaintColorRect(62, y, 1538, y + 1, COLOR_BG_GRID_FAINT);
	PaintColorRect(62, 78, 1538, 80, COLOR_BG_EDGE);
	PaintColorRect(62, 836, 1538, 838, COLOR_BG_SIDE);
	local sweepY = 84.0 + (sin(Time() * 0.8) + 1.0) * 372.0;
	PaintColorRect(62, sweepY, 1538, sweepY + 1, COLOR_BG_SWEEP);
}

function PaintPanel(x0, y0, x1, y1) {
	PaintColorRect(x0 - 8, y0 + 7, x1 + 8, y1 + 9, COLOR_BG_SHADOW);
	PaintColorRect(x0 - 3, y0 - 3, x1 + 3, y1 + 3, COLOR_BG_BEZEL);
	PaintColorRect(x0, y0, x1, y1, COLOR_PANEL_BG);
	PaintColorRect(x0, y0, x1, y0 + 3, COLOR_PANEL_BORDER);
	PaintColorRect(x0, y1 - 3, x1, y1, COLOR_PANEL_BORDER);
	PaintColorRect(x0, y0, x0 + 3, y1, COLOR_PANEL_BORDER);
	PaintColorRect(x1 - 3, y0, x1, y1, COLOR_PANEL_BORDER);
}

function Paint() {
	UpdateFromServer();
	PaintBackground();
	PaintColorText(78, 28, [104, 241, 220, 255], "MEDBAY TRIAGE // CASE ALLOCATION");
	PaintColorText(1120, 28, Phase == "complete" ? [83, 220, 150, 255] : [120, 180, 184, 255], "ROUND " + (Phase == "complete" ? 3 : Stage + 1).tostring() + " / 3");
	PaintResetButton();
	PaintSmallText(95, 115, [130, 180, 184, 255], "READ BOTH SYMPTOMS; ASSIGN EVERY CASE TO A COMPATIBLE BAY. PRIORITIZE HIGH ACUITY.");
	PaintPanel(80, 165, 950, 760);
	PaintPanel(980, 165, 1515, 760);
	PaintColorText(105, 180, [104, 241, 220, 255], "PATIENT QUEUE");
	PaintColorText(1005, 180, [104, 241, 220, 255], "TREATMENT BAYS");
	for (local i = 0; i < TriageCases_t.len(); i++) {
		local y = 245 + i * 82, c = TriageCases_t[i];
		PaintColorRect(105, y - 10, 920, y + 61, SelectedCase == i ? [22, 54, 66, 255] : [12, 30, 38, 255]);
		PaintColorRect(115, y - 2, 123, y + 51, c.assigned ? [83, 220, 150, 255] : [240, 200, 80, 255]);
		PaintColorText(145, y - 10, [120, 180, 184, 255], "CASE " + (i + 1).tostring() + "  ACUITY " + c.acuity.tostring());
		PaintSmallText(145 + 3, y + 36, [220, 232, 232, 255], SYMPTOM_NAMES[c.symA] + " + " + SYMPTOM_NAMES[c.symB]);
		if (c.assigned) PaintColorText(730 - 80, y + 4, [83, 220, 150, 255], "STABILIZED");
		else if (Feedback == i + 100) PaintColorText(735, y + 10, [240, 100, 90, 255], "ACUITY ORDER");
		else if (Feedback == i) PaintColorText(735, y + 10, [240, 100, 90, 255], "RECHECK BAY");
	}
	for (local b = 0; b < 3; b++) {
		local y = 245 + b * 165;
		PaintColorRect(1010, y, 1485, y + 115, [12, 30, 38, 255]);
		PaintColorRect(1010, y, 1020, y + 115, [104, 180, 240, 255]);
		PaintColorText(1040, y + 12, [104, 241, 220, 255], BAY_NAMES[b]);
		PaintSmallText(1040, y + 48, [120, 180, 184, 255], "CAPACITY " + BayPatientCounts_t[b].tostring() + " / 2");
		PaintSmallText(1040, y + 78, [130, 180, 184, 255], b == 0 ? "BLEED / FRACTURE / BURN" : (b == 1 ? "FEVER / RESPIRATORY" : "TOXIN / CHEMICAL"));
	}
	PaintSmallText(110, 790, [120, 180, 184, 255], SelectedCase >= 0 ? "SELECTED CASE " + (SelectedCase + 1).tostring() + " - CLICK A BAY" : "SELECT A CASE, THEN ASSIGN IT TO A BAY");
	
	if (Phase == "complete") {
		local view = GetDesignView();
		PaintComplete( view )
	}
}

function GetDesignView()
{
	local viewW = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0;
	local viewH = ScreenHeight().tofloat() * 0.65;
	return [ 0.0, 0.0, viewW, viewH ];
}

function X( view, value ) { return view[0] + value / DESIGN_W * view[2]; }
function Y( view, value ) { return view[1] + value / DESIGN_H * view[3]; }

function PaintColorRect2( view, x0, y0, x1, y1, color )
{
	self.PaintRectangle( X( view, x0 ), Y( view, y0 ), X( view, x1 ), Y( view, y1 ),
		color[0], color[1], color[2], color[3] );
}

function PaintComplete( view )
{
	local x0 = 350, x1 = 1250, y0 = 90, y1 = 176;
	PaintColorRect2( view, x0, y0, x1, y1, [ 8, 45, 42, 250 ] );
	PaintColorRect2( view, x0, y0, x1, y0 + 3, COLOR_WARN_GREEN );
	PaintColorRect2( view, x0, y1 - 3, x1, y1, COLOR_WARN_GREEN );
	PaintCenteredText( view, ( x0 + x1 ) * 0.5, y0 + 26, COLOR_HEADER_TEXT, "ALL PATIENTS STABILIZED" );
	PaintCenteredText( view, ( x0 + x1 ) * 0.5, y0 + 62, COLOR_HEADER_STATUS, "GOOD JOB" );
}

function PaintCenteredText( view, cx, cy, color, text )
{
	local w = self.GetTextWide( FONT_DEFAULTLARGE, text );
	local h = self.GetFontTall( FONT_DEFAULTLARGE );
	self.PaintText( X( view, cx ) - w * 0.5, Y( view, cy ) - h * 0.5,
		color[0], color[1], color[2], color[3], FONT_DEFAULTLARGE, text );
}

function Control(table) {
	local mx = ("mouse_x" in table) ? table["mouse_x"].tofloat() : 0.0, my = ("mouse_y" in table) ? table["mouse_y"].tofloat() : 0.0;
	local vw = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0, vh = ScreenHeight().tofloat() * 0.65;
	local x = mx / vw * 1600.0, y = my / vh * 900.0, left = ("mouse_left" in table) && table["mouse_left"], edge = left && !bLeftMouseDown;
	bLeftMouseDown = left;
	bHoverReset = Phase != "complete" && IsResetButton(x, y);
	if (!bSentStart && edge) {
		bSentStart = true;
		self.SendInput(INPUT_START);
		return;
	}
	if (edge && bHoverReset && Phase == "running") {
		self.SendInput(INPUT_RESET);
		SelectedCase = -1;
		return;
	}
	if (Phase != "running" || !edge) return;
	if (x >= 105 && x <= 920 && y >= 215 && y < 215 + TriageCases_t.len() * 82) {
		local idx = ((y - 215) / 82.0).tointeger();
		if (idx >= 0 && idx < TriageCases_t.len()) SelectedCase = idx;
		return;
	}
	if (SelectedCase < 0) return;
	for (local b = 0; b < 3; b++) {
		local by = 245 + b * 165;
		if (x >= 1010 && x <= 1485 && y >= by && y <= by + 115) {
			self.SendInput(INPUT_ASSIGN + SelectedCase * 10 + b);
			SelectedCase = -1;
			return;
		}
	}
}

function OnUpdate() {
	self.ForceSync();
	UpdateFromServer();
}
