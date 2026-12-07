FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");
const INPUT_START = 1;
const INPUT_RESET = 512;
const INPUT_ANGLE = 2048;
const INPUT_POWER = 3000;
const INPUT_LAUNCH = 4000;
const PLAYFIELD_X = 150.0;
const PLAYFIELD_Y = 150.0;
const PLAYFIELD_W = 1300.0;
const PLAYFIELD_H = 570.0;
const WORLD_W = 1200.0;
const WORLD_H = 900.0;
const AIM_PREVIEW_STEPS = 40;
const RESET_BTN_X = 1425.0;
const RESET_BTN_Y = 30.0;
const RESET_BTN_W = 105.0;
const RESET_BTN_H = 40.0;
Phase <- "standby";
Stage <- 0;
Angle <- 45;
Power <- 3;
XPos <- 120.0;
YPos <- 760.0;
Flying <- false;
SlingshotField_t <- [];
TrajectoryTrail_t <- [];
Asteroids_t <- [];
bAsteroidImpact <- false;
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
	PaintCenteredText(800.0, 425.0, [104, 241, 220, 255], "TARGETS ACQUIRED");
	PaintCenteredText(800.0, 475.0, [160, 220, 195, 255], "ALL PROBES ON TARGET");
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

function PlotX(worldX) {
	return PLAYFIELD_X + worldX / WORLD_W * PLAYFIELD_W;
}

function PlotY(worldY) {
	return PLAYFIELD_Y + worldY / WORLD_H * PLAYFIELD_H;
}

function PaintAsteroid(asteroid) {
	local cx = PlotX(asteroid[0]), cy = PlotY(asteroid[1]);
	local rx = asteroid[2] * PLAYFIELD_W / WORLD_W, ry = asteroid[2] * PLAYFIELD_H / WORLD_H;
	local rock = [110, 119, 124, 255], highlight = [157, 165, 165, 255], shadow = [55, 66, 72, 255];
	PaintColorRect(cx - rx * 0.55, cy - ry * 0.8, cx + rx * 0.55, cy + ry * 0.8, shadow);
	PaintColorRect(cx - rx * 0.8, cy - ry * 0.55, cx + rx * 0.8, cy + ry * 0.55, shadow);
	PaintColorRect(cx - rx * 0.45, cy - ry * 0.65, cx + rx * 0.45, cy + ry * 0.65, rock);
	PaintColorRect(cx - rx * 0.7, cy - ry * 0.4, cx + rx * 0.7, cy + ry * 0.4, rock);
	PaintColorRect(cx - rx * 0.45, cy - ry * 0.45, cx + rx * 0.25, cy - ry * 0.15, highlight);
	PaintColorRect(cx + rx * 0.1, cy + ry * 0.05, cx + rx * 0.4, cy + ry * 0.3, shadow);
	PaintColorRect(cx - rx * 0.25, cy + ry * 0.25, cx - rx * 0.05, cy + ry * 0.4, shadow);
}

function PredictTrajectory() {
	local points = [];
	if (Phase != "running" || Flying || SlingshotField_t.len() != 5) return points;

	local x = 120.0, y = 760.0;
	local radians = Angle.tofloat() * 3.14159265 / 180.0;
	local speed = 120.0 + Power * 45.0;
	local vx = cos(radians) * speed, vy = -sin(radians) * speed;
	points.push([x, y]);

	for (local i = 0; i < AIM_PREVIEW_STEPS; i++) {
		local dx = SlingshotField_t[0] - x, dy = SlingshotField_t[1] - y;
		local distSq = dx * dx + dy * dy;
		if (distSq < 100.0) distSq = 100.0;
		local dist = sqrt(distSq);
		local accel = SlingshotField_t[4] / distSq;
		vx += dx / dist * accel * 0.05;
		vy += dy / dist * accel * 0.05;
		x += vx * 0.05;
		y += vy * 0.05;

		local tx = x - SlingshotField_t[2], ty = y - SlingshotField_t[3];
		if (x < 0.0 || x > WORLD_W || y < 0.0 || y > WORLD_H) break;
		local atTarget = tx * tx + ty * ty < 48.0 * 48.0;
		if (i % 2 == 0 || atTarget) points.push([x, y]);
		if (atTarget) break;
	}
	return points;
}

function UpdateFromServer() {
	local p = self.GetString(0);
	if (p == "") return;
	local f = split(p, "|");
	if (f.len() < 9) return;
	Phase = f[0];
	Stage = f[1].tointeger();
	Angle = f[2].tointeger();
	Power = f[3].tointeger();
	XPos = f[4].tofloat();
	YPos = f[5].tofloat();
	Flying = f[6] == "1";
	SlingshotField_t = [];
	TrajectoryTrail_t = [];
	Asteroids_t = [];
	local fs = split(f[7], ",");
	for (local i = 0; i < fs.len(); i++)SlingshotField_t.push(fs[i].tofloat());
	if (f[8] != "" && f[8] != "-") {
		local ts = split(f[8], ";");
		for (local i = 0; i < ts.len(); i++) {
			local xy = split(ts[i], ",");
			if (xy.len() == 2) TrajectoryTrail_t.push([xy[0].tofloat(), xy[1].tofloat()]);
		}
	}
	if (f.len() > 9 && f[9] != "" && f[9] != "-") {
		local asteroids = split(f[9], ";");
		for (local i = 0; i < asteroids.len(); i++) {
			local values = split(asteroids[i], ",");
			if (values.len() == 3)
				Asteroids_t.push([values[0].tofloat(), values[1].tofloat(), values[2].tofloat()]);
		}
	}
	bAsteroidImpact = f.len() > 10 && f[10] == "1";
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
	PaintColorText(78, 28, [104, 241, 220, 255], "ORBITAL SLINGSHOT // GRAVITY LAB");
	PaintColorText(1110, 30, Phase == "complete" ? [83, 220, 150, 255] : [120, 180, 184, 255], "TARGET " + (Phase == "complete" ? 3 : Stage + 1).tostring() + " / 3");
	PaintResetButton();
	PaintPanel(110, 125, 1490, 745);
	PaintSmallText(PLAYFIELD_X + 18, PLAYFIELD_Y + 12, [160, 180, 184, 255],
		"DRIFTING ASTEROIDS // CONTACT RESTARTS STAGE");
	for (local x = PLAYFIELD_X + 260.0; x < PLAYFIELD_X + PLAYFIELD_W; x += 260.0) {
		PaintColorRect(x, PLAYFIELD_Y, x + 1, PLAYFIELD_Y + PLAYFIELD_H, [18, 42, 52, 80]);
	}
	for (local y = PLAYFIELD_Y + 114.0; y < PLAYFIELD_Y + PLAYFIELD_H; y += 114.0) {
		PaintColorRect(PLAYFIELD_X, y, PLAYFIELD_X + PLAYFIELD_W, y + 1, [18, 42, 52, 80]);
	}
	if (SlingshotField_t.len() == 5) {
		local wx = PlotX(SlingshotField_t[0]), wy = PlotY(SlingshotField_t[1]);
		local tx = PlotX(SlingshotField_t[2]), ty = PlotY(SlingshotField_t[3]);
		PaintColorRect(wx - 96, wy - 72, wx + 96, wy + 72, [32, 51, 78, 255]);
		PaintColorRect(wx - 64, wy - 48, wx + 64, wy + 48, [20, 38, 62, 255]);
		PaintColorRect(wx - 24, wy - 18, wx + 24, wy + 18, [104, 180, 240, 255]);
		PaintColorRect(tx - 48, ty - 36, tx + 48, ty + 36, [83, 220, 150, 255]);
		PaintColorRect(tx - 29, ty - 22, tx + 29, ty + 22, [8, 22, 30, 255]);
	}
	for (local i = 0; i < Asteroids_t.len(); i++) PaintAsteroid(Asteroids_t[i]);
	local preview = PredictTrajectory();
	for (local i = 1; i < preview.len(); i++) {
		local px = PlotX(preview[i][0]), py = PlotY(preview[i][1]);
		PaintColorRect(px - 3, py - 3, px + 3, py + 3, [67, 179, 205, 190]);
	}
	for (local i = 1; i < TrajectoryTrail_t.len(); i++) {
		local ax = PlotX(TrajectoryTrail_t[i - 1][0]), ay = PlotY(TrajectoryTrail_t[i - 1][1]);
		local bx = PlotX(TrajectoryTrail_t[i][0]), by = PlotY(TrajectoryTrail_t[i][1]);
		local dx = bx - ax, dy = by - ay;
		for (local k = 0; k < 8; k++) {
			local t = k.tofloat() / 8;
			PaintColorRect(ax + dx * t - 3, ay + dy * t - 2, ax + dx * t + 3, ay + dy * t + 2, [104, 241, 220, 255]);
		}
	}
	local sx = PlotX(XPos), sy = PlotY(YPos);
	PaintColorRect(sx - 15, sy - 11, sx + 15, sy + 11, [255, 255, 255, 255]);
	PaintPanel(110, 770, 1490, 850);
	PaintSmallText(145, 785 + 12, [120, 180, 184, 255], "ANGLE " + Angle.tostring() + " DEG");
	PaintColorRect(440, 780, 520, 830, [18, 40, 52, 255]);
	PaintColorText(465 + 10, 790 - 6, [104, 241, 220, 255], "-");
	PaintColorRect(530, 780, 610, 830, [18, 40, 52, 255]);
	PaintColorText(555 + 2, 790 - 6, [104, 241, 220, 255], "+");
	PaintSmallText(700, 785 + 12, [120, 180, 184, 255], "POWER " + Power.tostring());
	PaintColorRect(950, 780, 1030, 830, [18, 40, 52, 255]);
	PaintColorText(975 + 10, 790 - 6, [104, 241, 220, 255], "-");
	PaintColorRect(1040, 780, 1120, 830, [18, 40, 52, 255]);
	PaintColorText(1065 + 2, 790 - 6, [104, 241, 220, 255], "+");
	PaintColorRect(1200, 780, 1460, 830, Flying ? [40, 42, 45, 255] : [25, 70, 45, 255]);
	PaintColorText(1265 - 20, 790 - 6, [255, 255, 255, 255], Flying ? "IN FLIGHT" : "LAUNCH");
	if (bAsteroidImpact) {
		PaintColorRect(500, 395, 1100, 485, [48, 28, 20, 245]);
		PaintColorRect(500, 395, 1100, 399, [244, 139, 73, 255]);
		PaintCenteredText(800.0, 430.0, [255, 190, 130, 255], "ASTEROID IMPACT");
		PaintCenteredText(800.0, 465.0, [230, 215, 198, 255], "STAGE RESTARTED");
	}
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
	if (edge && bHoverReset && Phase == "running") {
		self.SendInput(INPUT_RESET);
		return;
	}
	if (Phase != "running" || !edge || Flying) return;
	if (x >= 440 && x <= 520 && y >= 780 && y <= 830) {
		if (Angle > 15) self.SendInput(INPUT_ANGLE + Angle - 15 - 10);
		return;
	}
	if (x >= 530 && x <= 610 && y >= 780 && y <= 830) {
		if (Angle < 105) self.SendInput(INPUT_ANGLE + Angle - 15 + 10);
		return;
	}
	if (x >= 950 && x <= 1030 && y >= 780 && y <= 830) {
		if (Power > 1) self.SendInput(INPUT_POWER + Power - 2);
		return;
	}
	if (x >= 1040 && x <= 1120 && y >= 780 && y <= 830) {
		if (Power < 5) self.SendInput(INPUT_POWER + Power);
		return;
	}
	if (x >= 1220 && x <= 1430 && y >= 780 && y <= 830) self.SendInput(INPUT_LAUNCH);
}

function OnUpdate() {
	self.ForceSync();
	UpdateFromServer();
}
