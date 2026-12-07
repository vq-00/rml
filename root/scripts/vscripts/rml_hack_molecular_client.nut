FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");
const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_BOND = 2048;
const RESET_BTN_X = 1425.0;
const RESET_BTN_Y = 30.0;
const RESET_BTN_W = 105.0;
const RESET_BTN_H = 40.0;
ATOM_NAMES <- ["H", "C", "O", "N", "S"];
Phase <- "standby";
Stage <- 0;
AtomValences_t <- [];
MolecularBonds_t <- [];
SelectedAtom <- -1;
PreviousStage <- -1;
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
	PaintCenteredText(800.0, 425.0, [104, 241, 220, 255], "COMPOUND VERIFIED");
	PaintCenteredText(800.0, 475.0, [160, 220, 195, 255], "REACTION SEQUENCE COMPLETE");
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

function AtomPos(i, count) {
	local spacing = 900.0 / (count > 1 ? count - 1 : 1);
	return [350.0 + i * spacing, 480.0 + (i%2 == 0 ? -90.0 : 90.0)];
}

function Degree(i) {
	local n = 0;
	for (local j = 0; j < MolecularBonds_t.len(); j++)if (MolecularBonds_t[j][0] == i || MolecularBonds_t[j][1] == i) n++;
	return n;
}

function UpdateFromServer() {
	local p = self.GetString(0);
	if (p == "") return;
	local f = split(p, "|");
	if (f.len() < 4) return;
	Phase = f[0];
	Stage = f[1].tointeger();
	AtomValences_t = [];
	MolecularBonds_t = [];
	if (PreviousStage != -1 && PreviousStage != Stage) SelectedAtom = -1;
	PreviousStage = Stage;
	local vs = split(f[2], ",");
	for (local i = 0; i < vs.len(); i++)AtomValences_t.push(vs[i].tointeger());
	if (f[3] != "" && f[3] != "-") {
		local bs = split(f[3], ";");
		for (local i = 0; i < bs.len(); i++) {
			local ab = split(bs[i], ",");
			if (ab.len() == 2) MolecularBonds_t.push([ab[0].tointeger(), ab[1].tointeger()]);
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
	PaintColorText(78, 28, [104, 241, 220, 255], "MOLECULAR FORGE // COMPOUND SYNTHESIS");
	PaintColorText(1110, 28, Phase == "complete" ? [83, 220, 150, 255] : [120, 180, 184, 255], "REACTION " + (Phase == "complete" ? 3 : Stage + 1).tostring() + " / 3");
	PaintResetButton();
	PaintSmallText(200, 125, [130, 180, 184, 255], "CONNECT ATOMS TO MATCH VALENCE  |  CLICK AN EXISTING BOND TO REMOVE IT");
	PaintPanel(130, 180, 1470, 760);
	for (local i = 0; i < MolecularBonds_t.len(); i++) {
		local a = AtomPos(MolecularBonds_t[i][0], AtomValences_t.len()), b = AtomPos(MolecularBonds_t[i][1], AtomValences_t.len());
		local dx = b[0] - a[0], dy = b[1] - a[1], steps = 40;
		for (local k = 0; k <= steps; k++) {
			local t = k.tofloat() / steps;
			PaintColorRect(a[0] + dx * t - 4, a[1] + dy * t - 4, a[0] + dx * t + 4, a[1] + dy * t + 4, [104, 180, 240, 255]);
		}
	}
	for (local i = 0; i < AtomValences_t.len(); i++) {
		local p = AtomPos(i, AtomValences_t.len()), deg = Degree(i), col = deg == AtomValences_t[i] ? [83, 220, 150, 255] : (SelectedAtom == i ? [240, 200, 80, 255] : [104, 241, 220, 255]);
		PaintColorRect(p[0] - 58, p[1] - 45, p[0] + 58, p[1] + 45, col);
		PaintColorRect(p[0] - 49, p[1] - 36, p[0] + 49, p[1] + 36, [8, 22, 30, 255]);
		PaintColorText(p[0] - 10, p[1] - 28, [255, 255, 255, 255], ATOM_NAMES[i]);
		PaintSmallText(p[0] - 24, p[1] + 10, col, deg.tostring() + " / " + AtomValences_t[i].tostring());
	}
	PaintSmallText(245, 795, [120, 180, 184, 255], "CLICK TWO ATOMS TO BOND  |  CLICK AN EXISTING BOND TO REMOVE IT");
	if (Phase == "complete") PaintComplete();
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
	if (!edge) return;
	if (bHoverReset && Phase == "running") {
		self.SendInput(INPUT_RESET);
		SelectedAtom = -1;
		return;
	}
	if (Phase != "running") return;
	local hit = -1;
	for (local i = 0; i < AtomValences_t.len(); i++) {
		local p = AtomPos(i, AtomValences_t.len()), dx = x - p[0], dy = y - p[1];
		if (dx * dx + dy * dy < 60.0 * 60.0) {
			hit = i;
			break;
		}
	}
	if (hit < 0) return;
	if (SelectedAtom < 0) SelectedAtom = hit;
	else if (hit == SelectedAtom) SelectedAtom = -1;
	else {
		self.SendInput(INPUT_BOND + SelectedAtom * 10 + hit);
		SelectedAtom = -1;
	}
}

function OnUpdate() {
	self.ForceSync();
	UpdateFromServer();
}
