FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");
const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_PLACE = 10000;
const INPUT_REMOVE = 90000;
const BOARD_SIZE = 6;
const RESET_BTN_X = 1425.0;
const RESET_BTN_Y = 30.0;
const RESET_BTN_W = 105.0;
const RESET_BTN_H = 40.0;
SHAPE_DEFS <- [
	[ [0, 0], [1, 0], [0, 1], [1, 1] ],
	[ [0, 0], [0, 1], [0, 2], [1, 2] ],
	[ [0, 0], [1, 0], [2, 0], [1, 1] ],
	[ [0, 0], [1, 0], [1, 1], [2, 1] ],
	[ [0, 0], [1, 0], [2, 0], [2, 1], [2, 2] ],
	[ [0, 0], [0, 1], [1, 1], [2, 1], [2, 2] ]
];
Phase <- "standby";
Stage <- 0;
PieceCount <- 3;
BlockedCells_t <- [];
CargoPieces_t <- [];
SelectedPiece <- -1;
SelectedRotation <- 0;
bSentStart <- false;
bRightMouseDown <- false;
bLeftMouseDown <- false;
PreviousStage <- -1;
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

function GetCells(id, rot) {
	local shape = SHAPE_DEFS[id], maxX = 0, maxY = 0, out = [];
	for (local i = 0; i < shape.len(); i++) {
		if (shape[i][0] > maxX) maxX = shape[i][0];
		if (shape[i][1] > maxY) maxY = shape[i][1];
	}
	for (local i = 0; i < shape.len(); i++) {
		local x = shape[i][0], y = shape[i][1], mx = maxX, my = maxY;
		for (local r = 0; r < rot; r++) {
			local nx = my - y, ny = x;
			y = ny;
			x = nx;
			local sw = mx;
			mx = my;
			my = sw;
		}
		out.push([x, y]);
	}
	return out;
}

function UpdateFromServer() {
	local p = self.GetString(0);
	if (p == "") return;
	local f = split(p, "|");
	if (f.len() < 5) return;
	Phase = f[0];
	Stage = f[1].tointeger();
	PieceCount = f[2].tointeger();
	if (PreviousStage != -1 && PreviousStage != Stage) {
		SelectedPiece = -1;
		SelectedRotation = 0;
	}
	PreviousStage = Stage;
	BlockedCells_t = [];
	if (f[3] != "" && f[3] != "-") {
		local bs = split(f[3], ",");
		for (local i = 0; i < bs.len(); i++)BlockedCells_t.push(bs[i].tointeger());
	}
	CargoPieces_t = [];
	local ps = split(f[4], ";");
	for (local i = 0; i < ps.len(); i++) {
		local v = split(ps[i], ",");
		if (v.len() == 4) CargoPieces_t.push({placed = v[0].tointeger() == 1, row = v[1].tointeger(), col = v[2].tointeger(), rotation = v[3].tointeger()});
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
	PaintColorText(78, 48, [104, 241, 220, 255], "CARGO BAY // STOWAGE");
	PaintColorText(1210, 50, Phase == "complete" ? [83, 220, 150, 255] : [120, 180, 184, 255], "STAGE " + (Phase == "complete" ? 3 : Stage + 1).tostring() + " / 3");
	PaintResetButton();
	PaintSmallText(80, 105, [130, 180, 184, 255], "LOAD EVERY MODULE - NO OVERLAPS, BLOCKED CELLS, OR PIECES OUTSIDE THE HOLD");
	PaintPanel(75, 170, 660, 800);
	PaintPanel(700, 170, 1510, 800);
	PaintColorText(95, 185, [104, 241, 220, 255], "CARGO MANIFEST");
	PaintColorText(730, 185, [104, 241, 220, 255], "HOLD GRID");
	for (local id = 0; id < PieceCount; id++) {
		local oy = 235 + id * 86;
		PaintColorRect(95, oy - 10, 630, oy + 67, SelectedPiece == id ? [22, 54, 66, 255] : [12, 30, 38, 255]);
		PaintColorText(110, oy, [120, 180, 184, 255], "MODULE " + (id + 1).tostring());
		local pieceRotation = SelectedPiece == id ? SelectedRotation : (CargoPieces_t.len() > id && CargoPieces_t[id].placed ? CargoPieces_t[id].rotation : 0);
		local cells = GetCells(id, pieceRotation);
		for (local j = 0; j < cells.len(); j++) PaintColorRect(340 + cells[j][0] * 16, oy + 8 + cells[j][1] * 16, 354 + cells[j][0] * 16, oy + 22 + cells[j][1] * 16, [104, 180, 240, 255]);
		if (CargoPieces_t.len() > id && CargoPieces_t[id].placed) PaintColorText(500, oy + 25, [83, 220, 150, 255], "STOWED");
	}
	local gx = 805.0, gy = 230.0, cell = 78.0;
	for (local r = 0; r < BOARD_SIZE; r++)for (local c = 0; c < BOARD_SIZE; c++) {
		local color = [12, 30, 38, 255], idx = r * BOARD_SIZE + c;
		for (local b = 0; b < BlockedCells_t.len(); b++)if (BlockedCells_t[b] == idx) color = [70, 38, 28, 255];
		PaintColorRect(gx + c * cell, gy + r * cell, gx + c * cell + 72, gy + r * cell + 72, color);
	}
	for (local id = 0; id < CargoPieces_t.len(); id++)if (CargoPieces_t[id].placed) {
		local cells = GetCells(id, CargoPieces_t[id].rotation);
		for (local j = 0; j < cells.len(); j++) {
			local x = gx + (CargoPieces_t[id].col + cells[j][0]) * cell, y = gy + (CargoPieces_t[id].row + cells[j][1]) * cell;
			PaintColorRect(x + 5, y + 5, x + 67, y + 67, [104 + id * 12, 140 + id * 8, 190, 255]);
		}
	}
	if (Phase == "complete") PaintColorText(620, 820, [83, 220, 150, 255], "ALL CARGO SECURED");
	else PaintSmallText(700, 820, [120, 180, 184, 255], "SELECT / PLACE  |  RIGHT-CLICK TO ROTATE");
}

function Control(table) {
	local mx = ("mouse_x" in table) ? table["mouse_x"].tofloat() : 0.0, my = ("mouse_y" in table) ? table["mouse_y"].tofloat() : 0.0;
	local vw = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0, vh = ScreenHeight().tofloat() * 0.65;
	local x = mx / vw * 1600.0, y = my / vh * 900.0;
	local left = ("mouse_left" in table) && table["mouse_left"], right = ("mouse_right" in table) && table["mouse_right"];
	local newLeft = left && !bLeftMouseDown;
	bLeftMouseDown = left;
	local newRight = right && !bRightMouseDown;
	bRightMouseDown = right;
	bHoverReset = Phase != "complete" && IsResetButton(x, y);
	if (!bSentStart && newLeft) {
		bSentStart = true;
		self.SendInput(INPUT_START);
		return;
	}
	if (newLeft && bHoverReset && Phase == "running") {
		self.SendInput(INPUT_RESET);
		SelectedPiece = -1;
		SelectedRotation = 0;
		return;
	}
	if (Phase != "running") return;
	if (newRight && x >= 90 && x < 650 && y >= 210 && y < 800) {
		local id = ((y - 225) / 86.0).tointeger();
		if (id >= 0 && id < PieceCount) {
			if (SelectedPiece != id) SelectedRotation = (CargoPieces_t.len() > id && CargoPieces_t[id].placed) ? CargoPieces_t[id].rotation : 0;
			SelectedPiece = id;
			SelectedRotation = (SelectedRotation + 1)%4;
		}
		return;
	}
	if (!newLeft) return;
	if (x >= 90 && x < 650 && y >= 220 && y < 800) {
		local id = ((y - 225) / 86.0).tointeger();
		if (id >= 0 && id < PieceCount) {
			SelectedPiece = id;
			SelectedRotation = (CargoPieces_t.len() > id && CargoPieces_t[id].placed) ? CargoPieces_t[id].rotation : 0;
		}
		return;
	}
	if (SelectedPiece < 0 || x < 805 || x >= 1273 || y < 230 || y >= 698) return;
	local col = ((x - 805) / 78.0).tointeger(), row = ((y - 230) / 78.0).tointeger();
	if (row < 0 || row >= BOARD_SIZE || col < 0 || col >= BOARD_SIZE) return;
	self.SendInput(INPUT_PLACE + SelectedPiece * 10000 + SelectedRotation * 1000 + row * 100 + col * 10);
}

function OnUpdate() {
	self.ForceSync();
	UpdateFromServer();
}
