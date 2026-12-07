FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");
const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_DOWN = 2;
const INPUT_UP = 3;
const INPUT_MOVE = 3000;
const DESIGN_W = 1600.0;
const DESIGN_H = 900.0;
const RESET_BTN_X = 1425.0;
const RESET_BTN_Y = 30.0;
const RESET_BTN_W = 105.0;
const RESET_BTN_H = 40.0;
const PLOT_X = 190.0;
const PLOT_W = 1220.0;
const PLOT_Y = 165.0;
const PLOT_H = 570.0;
Phase <- "standby";
Stage <- 0;
NextPoint <- 0;
WeldPath_t <- [];
bSentStart <- false;
bLeftMouseDown <- false;
LastSentX <- -1;
LastSentY <- -1;
bHoverReset <- false;

function DesignX(v) {
	return v * ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0 / DESIGN_W;
}

function DesignY(v) {
	return v * ScreenHeight().tofloat() * 0.65 / DESIGN_H;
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

function PaintCenteredText(cx, cy, c, s) {
	local textW = self.GetTextWide(FONT_DEFAULTLARGE, s);
	local textH = self.GetFontTall(FONT_DEFAULTLARGE);
	self.PaintText(DesignX(cx) - textW * 0.5, DesignY(cy) - textH * 0.5,
		c[0], c[1], c[2], c[3], FONT_DEFAULTLARGE, s);
}

function PaintComplete() {
	local x0 = 300.0, x1 = 1300.0, y0 = 385.0, y1 = 515.0;
	PaintColorRect(x0, y0, x1, y1, [8, 45, 42, 250]);
	PaintColorRect(x0, y0, x1, y0 + 4, [83, 220, 150, 255]);
	PaintColorRect(x0, y1 - 4, x1, y1, [83, 220, 150, 255]);
	PaintCenteredText(800.0, 425.0, [104, 241, 220, 255], "HULL INTEGRITY RESTORED");
	PaintCenteredText(800.0, 475.0, [160, 220, 195, 255], "ALL SEAMS WELDED");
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

function PlotX(value) {
	return PLOT_X + value * PLOT_W / 1000.0;
}

function PlotY(value) {
	return PLOT_Y + value * PLOT_H / 1000.0;
}

function Segment(x0, y0, x1, y1, c, halfW, halfH) {
	local dx = x1 - x0, dy = y1 - y0, steps = (fabs(dx) > fabs(dy) ? fabs(dx) : fabs(dy)).tointeger();
	if ( steps < 1 ) steps = 1;
	for ( local i = 0; i <= steps; i++ ) {
		local t = i.tofloat() / steps;
		PaintColorRect(x0 + dx * t - halfW, y0 + dy * t - halfH,
			x0 + dx * t + halfW, y0 + dy * t + halfH, c);
	}
}

function UpdateFromServer() {
	local packet = self.GetString(0);
	if ( packet == "") return;
	local f = split(packet, "|");
	if ( f.len() < 4 ) return;
	Phase = f[0];
	Stage = f[1].tointeger();
	NextPoint = f[2].tointeger();
	WeldPath_t = [];
	local pts = split(f[3], ";");
	for ( local i = 0; i < pts.len(); i++ ) {
		local xy = split(pts[i], ",");
		if ( xy.len() == 2 ) WeldPath_t.push([xy[0].tointeger(), xy[1].tointeger()]);
	}
	if ( Phase != "standby") bSentStart = true;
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
	PaintColorText(80, 28, [104, 241, 220, 255], "HULL PATCH // WELDING BAY");
	PaintColorText(1120, 28, Phase == "complete" ? [83, 220, 150, 255] : [120, 180, 184, 255], "ROUND " + (Phase == "complete" ? 3 : Stage + 1).tostring() + " / 3");
	PaintResetButton();
	PaintPanel(150, 145, 1450, 760);
	PaintSmallText(190, 105, [130, 180, 184, 255], "TRACE EACH SEAM IN ORDER - HOLD LEFT MOUSE AND FOLLOW THE WELD LINE");
	for (local x = PLOT_X + 100.0; x < PLOT_X + PLOT_W; x += 100.0)
		PaintColorRect(x, PLOT_Y, x + 1, PLOT_Y + PLOT_H, [18, 42, 52, 100]);
	for (local y = PLOT_Y + 100.0; y < PLOT_Y + PLOT_H; y += 100.0)
		PaintColorRect(PLOT_X, y, PLOT_X + PLOT_W, y + 1, [18, 42, 52, 100]);
	for ( local i = 0; i < WeldPath_t.len(); i++ ) {
		local px = PlotX(WeldPath_t[i][0]), py = PlotY(WeldPath_t[i][1]);
		if ( i > 0 ) {
			local prevX = PlotX(WeldPath_t[i - 1][0]), prevY = PlotY(WeldPath_t[i - 1][1]);
			Segment(prevX, prevY, px, py, [25, 83, 96, 255], 8, 6);
			Segment(prevX, prevY, px, py, [82, 174, 187, 255], 4, 3);
		}
		local marker = i < NextPoint ? [83, 220, 150, 255] : (i == NextPoint ? [240, 200, 80, 255] : [240, 100, 90, 255]);
		PaintColorRect(px - 16, py - 12, px + 16, py + 12, marker);
		PaintColorRect(px - 10, py - 7, px + 10, py + 7, [5, 13, 21, 255]);
	}
	PaintSmallText(190, 790, [120, 180, 184, 255], "WELD POINT " + NextPoint.tostring() + " / " + WeldPath_t.len().tostring());
	PaintColorRect(190, 825, 1410, 839, [18, 42, 52, 255]);
	local total = 21.0, complete = (Stage == 2 ? 12.0 + NextPoint : Stage == 1 ? 5.0 + NextPoint : NextPoint);
	PaintColorRect(190, 825, 190 + 1220.0 * complete / total, 839, [83, 220, 150, 255]);
	if (Phase == "complete") PaintComplete();
}

function Control(table) {
	local mx = ("mouse_x" in table) ? table["mouse_x"].tofloat() : 0.0;
	local my = ("mouse_y" in table) ? table["mouse_y"].tofloat() : 0.0;
	local viewW = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0;
	local viewH = ScreenHeight().tofloat() * 0.65;
	local down = ("mouse_left" in table) && table["mouse_left"];
	local designX = mx / viewW * DESIGN_W;
	local designY = my / viewH * DESIGN_H;
	if ( !down && Phase != "running" ) bLeftMouseDown = false;
	bHoverReset = Phase != "complete" && IsResetButton(designX, designY);
	if ( !bSentStart && down ) {
		bSentStart = true;
		self.SendInput(INPUT_START);
		return;
	}
	if ( bHoverReset ) {
		if ( down && !bLeftMouseDown && Phase == "running" ) {
			bLeftMouseDown = true;
			LastSentX = -1;
			LastSentY = -1;
			self.SendInput(INPUT_RESET);
			return;
		}
		if ( !down && bLeftMouseDown ) {
			bLeftMouseDown = false;
			if ( Phase == "running" ) self.SendInput(INPUT_UP);
			LastSentX = -1;
			LastSentY = -1;
		}
		return;
	}
	if ( Phase != "running") return;
	if ( down && !bLeftMouseDown ) {
		bLeftMouseDown = true;
		self.SendInput(INPUT_DOWN);
	}
	if ( !down && bLeftMouseDown ) {
		bLeftMouseDown = false;
		self.SendInput(INPUT_UP);
		LastSentX = -1;
		LastSentY = -1;
		return;
	}
	if ( down && bLeftMouseDown ) {
		local x = ((designX - PLOT_X) / PLOT_W * 1000.0).tointeger();
		local y = ((designY - PLOT_Y) / PLOT_H * 1000.0).tointeger();
		if ( x < 0 ) x = 0;
		if ( x > 999 ) x = 999;
		if ( y < 0 ) y = 0;
		if ( y > 999 ) y = 999;
		if ( fabs(x - LastSentX) + fabs(y - LastSentY) >= 3 ) {
			LastSentX = x;
			LastSentY = y;
			self.SendInput(INPUT_MOVE + x * 1000 + y);
		}
	}
}

function OnUpdate() {
	self.ForceSync();
	UpdateFromServer();
}
