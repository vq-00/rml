FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");
const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_PLACE = 10000;
const INPUT_REMOVE = 90000;
const BOARD_SIZE = 6;
const HOLD_GRID_X = 793.0;
const HOLD_GRID_Y = 230.0;
const HOLD_CELL_WIDTH = 104.0;
const HOLD_CELL_HEIGHT = 78.0;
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
MODULE_COLORS <- [
	[104, 180, 240, 255],
	[120, 210, 190, 255],
	[240, 190, 90, 255],
	[190, 140, 240, 255],
	[240, 130, 110, 255],
	[110, 210, 140, 255]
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
MouseDesignX <- -1.0;
MouseDesignY <- -1.0;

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
	PaintCenteredText(800.0, 425.0, [104, 241, 220, 255], "CARGO SECURED");
	PaintCenteredText(800.0, 475.0, [160, 220, 195, 255], "ALL MODULES STOWED");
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

function GetCells(id, rot) {
	if (id < 0 || id >= CargoPieces_t.len()) return [];
	local shape = SHAPE_DEFS[CargoPieces_t[id].shape], maxX = 0, maxY = 0, out = [];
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

function IsBlockedCell(index) {
	for (local i = 0; i < BlockedCells_t.len(); i++)
		if (BlockedCells_t[i] == index) return true;
	return false;
}

function CanPreviewPlace(id, row, col, rotation) {
	if (id < 0 || id >= CargoPieces_t.len()) return false;
	local cells = GetCells(id, rotation), occupied = [];
	for (local i = 0; i < CargoPieces_t.len(); i++) {
		if (i == id || !CargoPieces_t[i].placed) continue;
		local other = GetCells(i, CargoPieces_t[i].rotation);
		for (local j = 0; j < other.len(); j++)
			occupied.push((CargoPieces_t[i].row + other[j][1]) * BOARD_SIZE + CargoPieces_t[i].col + other[j][0]);
	}
	for (local i = 0; i < cells.len(); i++) {
		local cellRow = row + cells[i][1], cellCol = col + cells[i][0];
		if (cellRow < 0 || cellRow >= BOARD_SIZE || cellCol < 0 || cellCol >= BOARD_SIZE) return false;
		local index = cellRow * BOARD_SIZE + cellCol;
		if (IsBlockedCell(index)) return false;
		for (local j = 0; j < occupied.len(); j++)
			if (occupied[j] == index) return false;
	}
	return true;
}

function FindPlacedPiece(row, col) {
	for (local id = 0; id < CargoPieces_t.len(); id++) {
		if (!CargoPieces_t[id].placed) continue;
		local cells = GetCells(id, CargoPieces_t[id].rotation);
		for (local i = 0; i < cells.len(); i++)
			if (CargoPieces_t[id].row + cells[i][1] == row && CargoPieces_t[id].col + cells[i][0] == col)
				return id;
	}
	return -1;
}

function UpdateFromServer() {
	local p = self.GetString(0);
	if (p == "") return;
	local f = split(p, "|");
	if (f.len() < 5) return;
	local selectedPieceWasPlaced = SelectedPiece >= 0 && SelectedPiece < CargoPieces_t.len() &&
		CargoPieces_t[SelectedPiece].placed;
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
		if (v.len() == 5) CargoPieces_t.push({
			shape = v[0].tointeger(),
			placed = v[1].tointeger() == 1,
			row = v[2].tointeger(),
			col = v[3].tointeger(),
			rotation = v[4].tointeger()
		});
	}
	if (SelectedPiece >= 0 && SelectedPiece < CargoPieces_t.len() &&
		!selectedPieceWasPlaced && CargoPieces_t[SelectedPiece].placed) {
		SelectedPiece = -1;
		SelectedRotation = 0;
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

function PaintPlacementPreview() {
	if (Phase != "running" || SelectedPiece < 0 ||
		MouseDesignX < HOLD_GRID_X || MouseDesignX >= HOLD_GRID_X + BOARD_SIZE * HOLD_CELL_WIDTH ||
		MouseDesignY < HOLD_GRID_Y || MouseDesignY >= HOLD_GRID_Y + BOARD_SIZE * HOLD_CELL_HEIGHT)
		return;

	local col = ((MouseDesignX - HOLD_GRID_X) / HOLD_CELL_WIDTH).tointeger();
	local row = ((MouseDesignY - HOLD_GRID_Y) / HOLD_CELL_HEIGHT).tointeger();
	local valid = CanPreviewPlace(SelectedPiece, row, col, SelectedRotation);
	local cells = GetCells(SelectedPiece, SelectedRotation);
	local edge = valid ? [90, 235, 180, 230] : [255, 100, 86, 230];
	local fill = valid ? [40, 150, 115, 155] : [180, 55, 50, 165];
	for (local i = 0; i < cells.len(); i++) {
		local cellRow = row + cells[i][1], cellCol = col + cells[i][0];
		if (cellRow < 0 || cellRow >= BOARD_SIZE || cellCol < 0 || cellCol >= BOARD_SIZE) continue;
		local x = HOLD_GRID_X + cellCol * HOLD_CELL_WIDTH, y = HOLD_GRID_Y + cellRow * HOLD_CELL_HEIGHT;
		PaintColorRect(x + 2, y + 2, x + HOLD_CELL_WIDTH - 8, y + HOLD_CELL_HEIGHT - 8, edge);
		PaintColorRect(x + 6, y + 6, x + HOLD_CELL_WIDTH - 12, y + HOLD_CELL_HEIGHT - 12, fill);
	}
}

function Paint() {
	UpdateFromServer();
	PaintBackground();
	PaintColorText(78, 28, [104, 241, 220, 255], "CARGO BAY // STOWAGE");
	PaintColorText(1120, 28, Phase == "complete" ? [83, 220, 150, 255] : [120, 180, 184, 255], "STAGE " + (Phase == "complete" ? 3 : Stage + 1).tostring() + " / 3");
	PaintResetButton();
	PaintSmallText(80, 105, [130, 180, 184, 255], "LOAD EVERY MODULE - NO OVERLAPS, BLOCKED CELLS, OR PIECES OUTSIDE THE HOLD");
	PaintPanel(75, 170, 660, 800);
	PaintPanel(700, 170, 1510, 800);
	PaintColorText(95, 185, [104, 241, 220, 255], "CARGO MANIFEST");
	PaintColorText(730, 185, [104, 241, 220, 255], "HOLD GRID");
	local placedCount = 0;
	for (local i = 0; i < CargoPieces_t.len(); i++) if (CargoPieces_t[i].placed) placedCount++;
	PaintSmallText(1310, 196, [120, 180, 184, 255], "STOWED " + placedCount.tostring() + " / " + PieceCount.tostring());
	for (local id = 0; id < PieceCount; id++) {
		local oy = 235 + id * 86;
		local selected = SelectedPiece == id;
		local placed = CargoPieces_t.len() > id && CargoPieces_t[id].placed;
		local border = placed ? [55, 62, 66, 255] : (selected ? [104, 241, 220, 210] : [22, 52, 62, 210]);
		local fill = placed ? [18, 24, 29, 255] : (selected ? [17, 47, 57, 255] : [9, 24, 32, 255]);
		local textColor = placed ? [92, 102, 108, 255] : [190, 225, 228, 255];
		PaintColorRect(95, oy - 10, 630, oy + 67, border);
		PaintColorRect(98, oy - 7, 627, oy + 64, fill);
		if (selected) PaintColorRect(98, oy - 7, 104, oy + 64, [104, 241, 220, 255]);
		PaintSmallText(115, oy - 1, textColor, "MODULE " + (id + 1).tostring());
		local pieceRotation = selected ? SelectedRotation : (CargoPieces_t.len() > id ? CargoPieces_t[id].rotation : 0);
		local cells = GetCells(id, pieceRotation);
		for (local j = 0; j < cells.len(); j++) {
			local cellX = 340 + cells[j][0] * 16, cellY = oy + 8 + cells[j][1] * 16;
			PaintColorRect(cellX, cellY, cellX + 14, cellY + 14, placed ? [65, 75, 82, 255] : MODULE_COLORS[id]);
		}
		PaintSmallText(435, oy + 4, placed ? [80, 90, 96, 255] : [120, 180, 184, 255],
			"ROT " + (pieceRotation * 90).tostring() + " DEG");
		if (placed)
			PaintSmallText(435, oy + 30, [115, 125, 130, 255], "STOWED");
		else
			PaintSmallText(435, oy + 30, [95, 130, 140, 255], "IN MANIFEST");
	}
	for (local r = 0; r < BOARD_SIZE; r++)for (local c = 0; c < BOARD_SIZE; c++) {
		local x = HOLD_GRID_X + c * HOLD_CELL_WIDTH, y = HOLD_GRID_Y + r * HOLD_CELL_HEIGHT;
		local blocked = IsBlockedCell(r * BOARD_SIZE + c);
		PaintColorRect(x, y, x + HOLD_CELL_WIDTH - 6, y + HOLD_CELL_HEIGHT - 6,
			blocked ? [91, 48, 34, 255] : [23, 48, 58, 255]);
		PaintColorRect(x + 3, y + 3, x + HOLD_CELL_WIDTH - 9, y + HOLD_CELL_HEIGHT - 9,
			blocked ? [42, 29, 29, 255] : [8, 22, 30, 255]);
		if (blocked) {
			local centerX = x + HOLD_CELL_WIDTH * 0.5, centerY = y + HOLD_CELL_HEIGHT * 0.5;
			PaintColorRect(centerX - 11, centerY - 2, centerX + 11, centerY + 2, [185, 90, 60, 255]);
			PaintColorRect(centerX - 2, centerY - 11, centerX + 2, centerY + 11, [185, 90, 60, 255]);
		}
	}
	for (local id = 0; id < CargoPieces_t.len(); id++)if (CargoPieces_t[id].placed) {
		local cells = GetCells(id, CargoPieces_t[id].rotation);
		for (local j = 0; j < cells.len(); j++) {
			local x = HOLD_GRID_X + (CargoPieces_t[id].col + cells[j][0]) * HOLD_CELL_WIDTH;
			local y = HOLD_GRID_Y + (CargoPieces_t[id].row + cells[j][1]) * HOLD_CELL_HEIGHT;
			PaintColorRect(x + 4, y + 4, x + HOLD_CELL_WIDTH - 10, y + HOLD_CELL_HEIGHT - 10, [22, 38, 52, 255]);
			PaintColorRect(x + 12, y + 10, x + HOLD_CELL_WIDTH - 12, y + HOLD_CELL_HEIGHT - 10, MODULE_COLORS[id]);
		}
	}
	PaintPlacementPreview();
	if (Phase == "complete") PaintComplete();
	else if (SelectedPiece >= 0)
		PaintSmallText(300, 840, [120, 180, 184, 255], "LEFT-CLICK TO PLACE  |  RIGHT-CLICK TO ROTATE  |  RESELECT TO DESELECT");
	else
		PaintSmallText(350, 840, [120, 180, 184, 255], "SELECT MODULE  |  RIGHT-CLICK A STOWED MODULE TO UNLOAD");
}

function Control(table) {
	local mx = ("mouse_x" in table) ? table["mouse_x"].tofloat() : 0.0, my = ("mouse_y" in table) ? table["mouse_y"].tofloat() : 0.0;
	local vw = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0, vh = ScreenHeight().tofloat() * 0.65;
	local x = mx / vw * 1600.0, y = my / vh * 900.0;
	MouseDesignX = x;
	MouseDesignY = y;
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
	if (newRight && SelectedPiece >= 0 && SelectedPiece < PieceCount) {
		SelectedRotation = (SelectedRotation + 1) % 4;
		return;
	}
	if (newRight && x >= HOLD_GRID_X && x < HOLD_GRID_X + BOARD_SIZE * HOLD_CELL_WIDTH &&
		y >= HOLD_GRID_Y && y < HOLD_GRID_Y + BOARD_SIZE * HOLD_CELL_HEIGHT) {
		local col = ((x - HOLD_GRID_X) / HOLD_CELL_WIDTH).tointeger();
		local row = ((y - HOLD_GRID_Y) / HOLD_CELL_HEIGHT).tointeger();
		local pieceId = FindPlacedPiece(row, col);
		if (pieceId >= 0) self.SendInput(INPUT_REMOVE + pieceId);
		return;
	}
	if (!newLeft) return;
	if (x >= 90 && x < 650 && y >= 220 && y < 800) {
		local id = ((y - 225) / 86.0).tointeger();
		if (id >= 0 && id < PieceCount) {
			if (CargoPieces_t.len() > id && CargoPieces_t[id].placed) return;
			if (SelectedPiece == id) {
				SelectedPiece = -1;
				SelectedRotation = 0;
			} else {
				SelectedPiece = id;
				SelectedRotation = CargoPieces_t.len() > id ? CargoPieces_t[id].rotation : 0;
			}
		}
		return;
	}
	if (SelectedPiece < 0 || x < HOLD_GRID_X || x >= HOLD_GRID_X + BOARD_SIZE * HOLD_CELL_WIDTH ||
		y < HOLD_GRID_Y || y >= HOLD_GRID_Y + BOARD_SIZE * HOLD_CELL_HEIGHT) return;
	local col = ((x - HOLD_GRID_X) / HOLD_CELL_WIDTH).tointeger();
	local row = ((y - HOLD_GRID_Y) / HOLD_CELL_HEIGHT).tointeger();
	if (row < 0 || row >= BOARD_SIZE || col < 0 || col >= BOARD_SIZE) return;
	self.SendInput(INPUT_PLACE + SelectedPiece * 10000 + SelectedRotation * 1000 + row * 100 + col * 10);
}

function OnUpdate() {
	self.ForceSync();
	UpdateFromServer();
}
