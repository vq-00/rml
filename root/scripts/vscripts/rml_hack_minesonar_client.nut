FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");
const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_REVEAL = 1000;
const INPUT_FLAG = 2000;
const BOARD_SIZE = 8;
const RESET_BTN_X = 1425.0;
const RESET_BTN_Y = 30.0;
const RESET_BTN_W = 105.0;
const RESET_BTN_H = 40.0;
Phase <- "standby";
Stage <- 0;
SonarCells_t <- [];
bSentStart <- false;
bLeftMouseDown <- false;
bRightMouseDown <- false;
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
	PaintSmallText(RESET_BTN_X + 32, RESET_BTN_Y + 12, text, "RESET");
}

function IsResetButton(x, y) {
	return x >= RESET_BTN_X && x <= RESET_BTN_X + RESET_BTN_W &&
		y >= RESET_BTN_Y && y <= RESET_BTN_Y + RESET_BTN_H;
}

function UpdateFromServer() {
	local p = self.GetString(0);
	if (p == "") return;
	local f = split(p, "|");
	if (f.len() < 3) return;
	Phase = f[0];
	Stage = f[1].tointeger();
	SonarCells_t = [];
	local values = split(f[2], ",");
	for (local i = 0; i < values.len(); i++)SonarCells_t.push(values[i].tointeger());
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
	PaintColorText(78, 48, [104, 241, 220, 255], "MINEFIELD SONAR // SECTOR " + (Stage + 1).tostring());
	PaintSmallText(1160, 53, Phase == "complete" ? [83, 220, 150, 255] : [120, 180, 184, 255], Phase == "complete" ? "SECTOR CLEARED" : "NO TIMER  |  NO LIVES");
	PaintResetButton();
	PaintSmallText(250, 125, [130, 180, 184, 255], "LEFT: REVEAL   RIGHT: FLAG   -   USE SONAR COUNTS TO DEDUCE HAZARDS");
	PaintPanel(430, 180, 1070, 820);
	local gx = 440.0, gy = 190.0, cell = 78.0;
	for (local i = 0; i < SonarCells_t.len(); i++) {
		local row = (i / BOARD_SIZE).tointeger(), col = i%BOARD_SIZE;
		local x = gx + col * cell, y = gy + row * cell, v = SonarCells_t[i];
		local bg = v == -2 ? [120, 72, 25, 255] : (v == -1 ? [12, 30, 38, 255] : (v == 9 ? [120, 35, 35, 255] : [20, 47, 56, 255]));
		PaintColorRect(x, y, x + 72, y + 72, bg);
		if (v == -2) PaintColorText(x + 24, y + 18, [240, 200, 80, 255], "F");
		else if (v == 9) PaintColorText(x + 20, y + 18, [255, 255, 255, 255], "!");
		else if (v >= 0) {
			local c = v == 0 ? [120, 180, 184, 255] : v < 3 ? [83, 220, 150, 255] : [240, 200, 80, 255];
			PaintColorText(x + 26, y + 18, c, v == 0 ? "" : v.tostring());
		}
	}
	PaintSmallText(445, 835, [120, 180, 184, 255], "BOARD " + BOARD_SIZE.tostring() + " x " + BOARD_SIZE.tostring() + "     STAGED PUZZLE " + (Stage + 1).tostring() + " / 3");
	if (Phase == "complete") PaintColorText(590, 805, [83, 220, 150, 255], "SONAR GRID FULLY MAPPED");
}

function Control(table) {
	local mx = ("mouse_x" in table) ? table["mouse_x"].tofloat() : 0.0, my = ("mouse_y" in table) ? table["mouse_y"].tofloat() : 0.0;
	local vw = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0, vh = ScreenHeight().tofloat() * 0.65;
	local x = mx / vw * 1600.0, y = my / vh * 900.0;
	local left = ("mouse_left" in table) && table["mouse_left"], right = ("mouse_right" in table) && table["mouse_right"];
	local newLeft = left && !bLeftMouseDown, newRight = right && !bRightMouseDown;
	bLeftMouseDown = left;
	bRightMouseDown = right;
	bHoverReset = Phase != "complete" && IsResetButton(x, y);
	if (!bSentStart && (newLeft || newRight)) {
		bSentStart = true;
		self.SendInput(INPUT_START);
		return;
	}
	if (newLeft && bHoverReset && Phase == "running") {
		self.SendInput(INPUT_RESET);
		return;
	}
	if (Phase != "running" || (!newLeft && !newRight)) return;
	local col = ((x - 440) / 78.0).tointeger(), row = ((y - 190) / 78.0).tointeger();
	if (x < 440 || x >= 1064 || y < 190 || y >= 814 || row < 0 || row >= BOARD_SIZE || col < 0 || col >= BOARD_SIZE) return;
	local idx = row * BOARD_SIZE + col;
	self.SendInput((newRight ? INPUT_FLAG : INPUT_REVEAL) + idx);
}

function OnUpdate() {
	self.ForceSync();
	UpdateFromServer();
}
