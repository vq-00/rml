FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");
const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_CAPTURE = 1000000;
const RESET_BTN_X = 1425.0;
const RESET_BTN_Y = 30.0;
const RESET_BTN_W = 105.0;
const RESET_BTN_H = 40.0;
Phase <- "standby";
Stage <- 0;
Captured <- 0;
SalvageTargets_t <- [];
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
	PaintCenteredText(800.0, 425.0, [104, 241, 220, 255], "SALVAGE SECURED");
	PaintCenteredText(800.0, 475.0, [160, 220, 195, 255], "MANIFEST COMPLETE");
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
	if (f.len() < 4) return;
	Phase = f[0];
	Stage = f[1].tointeger();
	Captured = f[2].tointeger();
	SalvageTargets_t = [];
	if (f[3] != "") {
		local ts = split(f[3], ";");
		for (local i = 0; i < ts.len(); i++) {
			local v = split(ts[i], ",");
			if (v.len() == 3) SalvageTargets_t.push({x = v[0].tofloat(), y = v[1].tofloat(), captured = v[2].tointeger() == 1});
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
	PaintColorText(78, 28, [104, 241, 220, 255], "SALVAGE HARVESTER // TRACTOR ARRAY");
	PaintColorText(1100, 28, Phase == "complete" ? [83, 220, 150, 255] : [120, 180, 184, 255], "FIELD " + (Stage + 1).tostring() + " / 3");
	PaintResetButton();
	PaintPanel(100, 125, 1500, 760);
	for (local x = 140; x < 1480; x += 80)PaintColorRect(x, 140, x + 1, 745, [18, 42, 52, 100]);
	for (local y = 180; y < 745; y += 70)PaintColorRect(120, y, 1480, y + 1, [18, 42, 52, 100]);
	for (local i = 0; i < SalvageTargets_t.len(); i++) {
		local t = SalvageTargets_t[i], cx = t.x * 1.6, cy = t.y * 0.9;
		local col = t.captured ? [60, 95, 80, 255] : [240, 200, 80, 255];
		PaintColorRect(cx - 24, cy - 24, cx + 24, cy + 24, col);
		PaintColorRect(cx - 16, cy - 16, cx + 16, cy + 16, [8, 22, 30, 255]);
		PaintColorRect(cx - 5, cy - 5, cx + 5, cy + 5, t.captured ? [83, 220, 150, 255] : [104, 241, 220, 255]);
		if (!t.captured) PaintSmallText(cx + 28, cy - 10, [120, 180, 184, 255], "LOCK " + (i + 1).tostring());
	}
	PaintSmallText(120, 790, [120, 180, 184, 255], "CLICK TO CAPTURE  |  MISSES DO NOT COST PROGRESS  |  TARGETS CYCLE BACK INTO VIEW");
	PaintColorRect(120, 830, 1480, 844, [18, 42, 52, 255]);
	local total = SalvageTargets_t.len(), fraction = total > 0 ? Captured.tofloat() / total : 0.0;
	PaintColorRect(120, 830, 120 + 1360 * fraction, 844, [83, 220, 150, 255]);
	if (Phase == "complete") PaintComplete();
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
	local nx = (x / 1600.0 * 1000.0).tointeger(), ny = (y / 900.0 * 1000.0).tointeger();
	if (nx < 0) nx = 0;
	if (nx > 999) nx = 999;
	if (ny < 0) ny = 0;
	if (ny > 999) ny = 999;
	self.SendInput(INPUT_CAPTURE + nx * 1000 + ny);
}

function OnUpdate() {
	self.ForceSync();
	UpdateFromServer();
}
