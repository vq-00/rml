FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");
const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_THRUST = 2048;
const RESET_BTN_X = 1425.0;
const RESET_BTN_Y = 30.0;
const RESET_BTN_W = 105.0;
const RESET_BTN_H = 40.0;
const BUTTON_WIDTH = 88.0;
const BUTTON_HEIGHT = 40.0;
const BUTTON_UP_X = 1212.0;
const BUTTON_ROW_Y = 828.0;
const BUTTON_UP_Y = 780.0;
const BUTTON_LEFT_X = 1112.0;
const BUTTON_DOWN_X = 1212.0;
const BUTTON_RIGHT_X = 1312.0;
Phase <- "standby";
Stage <- 0;
XPos <- 130.0;
YPos <- 760.0;
VelX <- 0.0;
VelY <- 0.0;
Gas <- 1.0;
DockX <- 850.0;
DockY <- 170.0;
DockingHazards_t <- [];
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
	PaintCenteredText(800.0, 425.0, [104, 241, 220, 255], "DOCKING COMPLETE");
	PaintCenteredText(800.0, 475.0, [160, 220, 195, 255], "ALL MODULES DOCKED");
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
	PaintSmallText(RESET_BTN_X + 8, RESET_BTN_Y + 8, text, "RESET");
}

function IsResetButton(x, y) {
	return x >= RESET_BTN_X && x <= RESET_BTN_X + RESET_BTN_W &&
		y >= RESET_BTN_Y && y <= RESET_BTN_Y + RESET_BTN_H;
}

function PaintDirectionButton(x, y, label) {
	PaintColorRect(x, y, x + BUTTON_WIDTH, y + BUTTON_HEIGHT, [18, 40, 52, 255]);
	PaintColorRect(x, y, x + BUTTON_WIDTH, y + 2, [61, 163, 157, 200]);
	PaintColorText(x + BUTTON_WIDTH * 0.5 - 9, y + 4, [104, 241, 220, 255], label);
}

function UpdateFromServer() {
	local p = self.GetString(0);
	if (p == "") return;
	local f = split(p, "|");
	if (f.len() < 10) return;
	Phase = f[0];
	Stage = f[1].tointeger();
	Gas = f[2].tofloat();
	XPos = f[3].tofloat();
	YPos = f[4].tofloat();
	VelX = f[5].tofloat();
	VelY = f[6].tofloat();
	DockX = f[7].tofloat();
	DockY = f[8].tofloat();
	DockingHazards_t = [];
	if (f[9] != "") {
		local hs = split(f[9], ";");
		for (local i = 0; i < hs.len(); i++) {
			local v = split(hs[i], ",");
			if (v.len() == 3) DockingHazards_t.push([v[0].tofloat(), v[1].tofloat(), v[2].tofloat()]);
		}
	}
	if (Phase != "standby") bSentStart = true;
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
	PaintColorText(78, 28, [104, 241, 220, 255], "EVA DOCKING // THRUSTER CONTROL");
	PaintColorText(1120, 28, Phase == "complete" ? [83, 220, 150, 255] : [120, 180, 184, 255], "ROUND " + (Phase == "complete" ? 3 : Stage + 1).tostring() + " / 3");
	PaintResetButton();
	PaintPanel(105, 115, 1495, 760);
	local sx = 120 + XPos * 1.1, sy = 100 + YPos * 0.78, dx = 120 + DockX * 1.1, dy = 100 + DockY * 0.78;
	for (local i = 0; i < DockingHazards_t.len(); i++) {
		local hx = 120 + DockingHazards_t[i][0] * 1.1, hy = 100 + DockingHazards_t[i][1] * 0.78, hr = DockingHazards_t[i][2] * 0.8;
		PaintColorRect(hx - hr, hy - hr, hx + hr, hy + hr, [100, 38, 30, 255]);
		PaintColorRect(hx - hr + 8, hy - hr + 8, hx + hr - 8, hy + hr - 8, [22, 32, 38, 255]);
	}
	PaintColorRect(dx - 38, dy - 38, dx + 38, dy + 38, [83, 220, 150, 255]);
	PaintColorRect(dx - 26, dy - 26, dx + 26, dy + 26, [8, 22, 30, 255]);
	PaintColorRect(sx - 15, sy - 15, sx + 15, sy + 15, [104, 241, 220, 255]);
	PaintColorRect(sx - 5, sy - 5, sx + 5, sy + 5, [255, 255, 255, 255]);
	PaintPanel(105, 770, 1495, 880);
	PaintSmallText(170, 784, [130, 180, 184, 255], "GAS");
	PaintSmallText(240, 784, GetGasColor(), ( Gas * 100.0 ).tointeger() + "%" );
	PaintSmallText(170, 812, [120, 180, 184, 255], "VELOCITY  X " + VelX.tointeger().tostring() + "   Y " + VelY.tointeger().tostring());
	PaintSmallText(170, 840, [130, 180, 184, 255], "BRAKE BEFORE DOCKING");
	PaintDirectionButton(BUTTON_UP_X, BUTTON_UP_Y, "⇧");
	PaintDirectionButton(BUTTON_LEFT_X, BUTTON_ROW_Y, "⇦");
	PaintDirectionButton(BUTTON_DOWN_X, BUTTON_ROW_Y, "⇩");
	PaintDirectionButton(BUTTON_RIGHT_X, BUTTON_ROW_Y, "⇨");
	if (Phase == "complete") PaintComplete();
}

function GetGasColor()
{
	return [ 255 * ( 1.0 - Gas ), 255 * Gas, 0, 255 ];
}

function Control(table) {
	local mx = ("mouse_x" in table) ? table["mouse_x"].tofloat() : 0.0, my = ("mouse_y" in table) ? table["mouse_y"].tofloat() : 0.0;
	local vw = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0, vh = ScreenHeight().tofloat() * 0.65;
	local x = mx / vw * 1600.0, y = my / vh * 900.0, left = ("mouse_left" in table) && table["mouse_left"];
	local edge = left && !bLeftMouseDown;
	bLeftMouseDown = left;
	bHoverReset = Phase != "complete" && IsResetButton(x, y);
	if (!bSentStart && edge) {
		bSentStart = true;
		self.SendInput(INPUT_START);
		return;
	}
	if (edge && bHoverReset && Phase == "running") {
		self.SendInput(INPUT_RESET);
		return;
	}
	
	if (Phase != "running" || !edge) return;
	local dir = -1;
	if (x >= BUTTON_UP_X && x <= BUTTON_UP_X + BUTTON_WIDTH &&
		y >= BUTTON_UP_Y && y <= BUTTON_UP_Y + BUTTON_HEIGHT) dir = 2;
	else if (x >= BUTTON_LEFT_X && x <= BUTTON_LEFT_X + BUTTON_WIDTH &&
		y >= BUTTON_ROW_Y && y <= BUTTON_ROW_Y + BUTTON_HEIGHT) dir = 0;
	else if (x >= BUTTON_DOWN_X && x <= BUTTON_DOWN_X + BUTTON_WIDTH &&
		y >= BUTTON_ROW_Y && y <= BUTTON_ROW_Y + BUTTON_HEIGHT) dir = 3;
	else if (x >= BUTTON_RIGHT_X && x <= BUTTON_RIGHT_X + BUTTON_WIDTH &&
		y >= BUTTON_ROW_Y && y <= BUTTON_ROW_Y + BUTTON_HEIGHT) dir = 1;
	if (dir >= 0) self.SendInput(INPUT_THRUST + dir);
}

function OnUpdate() {
	self.ForceSync();
	UpdateFromServer();
}
