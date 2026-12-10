FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");

const DESIGN_W = 1600.0;
const DESIGN_H = 900.0;
const SLIDER_X = 225.0;
const SLIDER_W = 1110.0;
const SLIDER_Y = 625.0;
const RESET_X = 1425.0;
const RESET_Y = 30.0;
const RESET_W = 105.0;
const RESET_H = 40.0;
const CONFIRM_X = 1390.0;
const CONFIRM_Y = 700.0;
const CONFIRM_W = 105.0;
const CONFIRM_H = 40.0;
const SAFETY_X = 380.0;
const SAFETY_Y = 774.0;
const SAFETY_W = 105.0;
const SAFETY_H = 40.0;
const INPUT_RESET = 512;
const INPUT_SET_SPEED = 2000;
const INPUT_CONFIRM_SPEED = 4000;
const INPUT_TOGGLE_SAFETY = 8000;

COLOR_BG_SHADOW <- [0, 0, 0, 155];
COLOR_BG_FRAME <- [5, 13, 21, 255];
COLOR_BG_BEZEL <- [20, 57, 65, 230];
COLOR_BG_SCREEN <- [4, 12, 20, 255];
COLOR_BG_EDGE <- [61, 163, 157, 180];
COLOR_BG_BOTTOM <- [18, 55, 67, 230];
COLOR_BG_SIDE <- [34, 102, 111, 180];
COLOR_GRID <- [18, 42, 52, 72];
COLOR_PANEL <- [5, 13, 21, 245];
COLOR_PANEL_BORDER <- [61, 163, 157, 200];
COLOR_ACCENT <- [104, 241, 220, 255];
COLOR_DIM <- [120, 180, 184, 255];

Phase <- "standby";
Speed <- 30;
SpeedUnc <- 30;
ActualSpeed <- 0;
VisualSpeed <- 0.0;
LastAnimationTime <- Time();
BeltTravel <- 0.0;
PackageTravel <- 0.0;
bAnimationInitialized <- false;
MotorCurrent <- 0;
BeltLoad <- 0;
MotorTemperature <- 0;
Throughput <- 0;
BeltTension <- 0;
PackageCount <- 0;
bDragging <- false;
bLeftMouseDown <- false;
bHoverReset <- false;
bHoverConfirm <- false;
bSafetyOn <- true;

function GetDesignView()
{
	local width = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0;
	local height = ScreenHeight().tofloat() * 0.65;
	return [0.0, 0.0, width, height];
}

function X(view, value) { return view[0] + value / DESIGN_W * view[2]; }
function Y(view, value) { return view[1] + value / DESIGN_H * view[3]; }

function PaintRect(view, x0, y0, x1, y1, color)
{
	self.PaintRectangle(X(view, x0), Y(view, y0), X(view, x1), Y(view, y1),
		color[0], color[1], color[2], color[3]);
}

function PaintText(view, x, y, color, text)
{
	self.PaintText(X(view, x), Y(view, y), color[0], color[1], color[2], color[3],
		FONT_DEFAULTLARGE, text);
}

function PaintSmallText(view, x, y, color, text)
{
	self.PaintText(X(view, x), Y(view, y), color[0], color[1], color[2], color[3],
		FONT_SMALL, text);
}

function PaintCenteredText(view, cx, cy, color, text)
{
	local textWidth = self.GetTextWide(FONT_DEFAULTLARGE, text);
	local textHeight = self.GetFontTall(FONT_DEFAULTLARGE);
	self.PaintText(X(view, cx) - textWidth * 0.5, Y(view, cy) - textHeight * 0.5,
		color[0], color[1], color[2], color[3], FONT_DEFAULTLARGE, text);
}

function PaintPanel(view, x0, y0, x1, y1)
{
	PaintRect(view, x0 - 7, y0 + 6, x1 + 7, y1 + 8, COLOR_BG_SHADOW);
	PaintRect(view, x0 - 3, y0 - 3, x1 + 3, y1 + 3, COLOR_BG_BEZEL);
	PaintRect(view, x0, y0, x1, y1, COLOR_PANEL);
	PaintRect(view, x0, y0, x1, y0 + 3, COLOR_PANEL_BORDER);
	PaintRect(view, x0, y1 - 3, x1, y1, COLOR_PANEL_BORDER);
	PaintRect(view, x0, y0, x0 + 3, y1, COLOR_PANEL_BORDER);
	PaintRect(view, x1 - 3, y0, x1, y1, COLOR_PANEL_BORDER);
}

function PaintBackground(view)
{
	PaintRect(view, -16, 8, 1616, 912, COLOR_BG_SHADOW);
	PaintRect(view, -8, 0, 1608, 900, COLOR_BG_FRAME);
	PaintRect(view, -4, 4, 1604, 896, COLOR_BG_BEZEL);
	PaintRect(view, 0, 8, 1600, 892, COLOR_BG_SCREEN);
	PaintRect(view, 0, 8, 1600, 12, COLOR_BG_EDGE);
	PaintRect(view, 0, 888, 1600, 892, COLOR_BG_BOTTOM);
	PaintRect(view, 0, 12, 5, 888, COLOR_BG_SIDE);
	PaintRect(view, 1595, 12, 1600, 888, COLOR_BG_SIDE);
	for (local x = 80; x <= 1520; x += 80)
		PaintRect(view, x, 84, x + 1, 836, COLOR_GRID);
	for (local y = 84; y <= 836; y += 27)
		PaintRect(view, 62, y, 1538, y + 1, [18, 42, 52, 48]);
	PaintRect(view, 62, 78, 1538, 80, COLOR_BG_EDGE);
	PaintRect(view, 62, 836, 1538, 838, COLOR_BG_SIDE);
	local sweepY = 84.0 + (sin(Time() * 0.8) + 1.0) * 372.0;
	PaintRect(view, 62, sweepY, 1538, sweepY + 1, [73, 184, 176, 25]);
}

function PaintHeader(view)
{
	PaintText(view, 78, 28, COLOR_ACCENT, "CONVEYOR DRIVE // LINE C-04");
	PaintSmallText(view, 1270, 38, Phase == "complete" ? [83, 220, 150, 255] : COLOR_DIM,
		Phase == "complete" ? "AT MAX" : "MANUAL");
	PaintRect(view, RESET_X, RESET_Y, RESET_X + RESET_W, RESET_Y + RESET_H,
		bHoverReset && Phase != "complete" ? [140, 55, 55, 255] : [75, 30, 30, 255]);
	PaintRect(view, RESET_X, RESET_Y, RESET_X + RESET_W, RESET_Y + 2, [190, 75, 70, 255]);
	PaintSmallText(view, RESET_X + 8, RESET_Y + 12,
		Phase == "complete" ? [135, 145, 150, 255] : [255, 215, 215, 255], "RESET");
}

function PaintBelt(view)
{
	PaintPanel(view, 85, 112, 790, 472);
	PaintText(view, 112, 130, COLOR_ACCENT, "CONVEYOR OVERVIEW");
	PaintSmallText(view, 112, 166, COLOR_DIM, "DRIVE UNIT M-04");

	local left = 130.0, right = 750.0, top = 225.0, bottom = 355.0;
	PaintRect(view, left + 12, top + 4, right - 12, bottom - 4, [0, 0, 0, 130]);
	PaintRect(view, left + 18, top, right - 18, top + 15, [87, 107, 112, 255]);
	PaintRect(view, left + 18, bottom - 15, right - 18, bottom, [70, 88, 94, 255]);
	PaintRect(view, left + 25, top + 15, right - 25, bottom - 15, [27, 45, 50, 255]);
	PaintRect(view, left + 25, top + 15, right - 25, top + 20, [46, 68, 72, 255]);
	PaintRect(view, left + 25, bottom - 20, right - 25, bottom - 15, [15, 29, 34, 255]);
	for (local i = 0; i < 11; i++) {
		local cleatX = left + 26 + i * 54 - BeltTravel;
		while (cleatX < left + 26) cleatX += 594.0;
		while (cleatX > right - 26) cleatX -= 594.0;
		if (cleatX >= left + 26 && cleatX <= right - 26)
			PaintRect(view, cleatX, top + 21, cleatX + 3, bottom - 21, [64, 86, 91, 255]);
	}
	PaintRect(view, left + 14, top - 3, left + 24, bottom + 3, [113, 133, 138, 255]);
	PaintRect(view, right - 24, top - 3, right - 14, bottom + 3, [113, 133, 138, 255]);
	PaintRect(view, left + 18, top + 2, right - 18, top + 5, [169, 183, 183, 255]);
	PaintRect(view, left + 18, bottom - 5, right - 18, bottom - 2, [44, 58, 64, 255]);
	for (local i = 0; i < 1; i++) {
		local offset = 520.0 - PackageTravel - i * 79.0;
		while (offset < 0.0) offset += 520.0;
		while (offset >= 520.0) offset -= 520.0;
		local boxX = left + 32.0 + offset;
		local boxY = top + 42.0 + (i % 2) * 10.0;
		local packageColor = i % 3 == 0 ? [55, 220, 31, 255] : [38, 155, 81, 255];
		PaintRect(view, boxX + 4, boxY + 4, boxX + 45, boxY + 37, [0, 0, 0, 120]);
		PaintRect(view, boxX, boxY, boxX + 41, boxY + 33, packageColor);
		PaintRect(view, boxX + 3, boxY + 3, boxX + 38, boxY + 6, [222, 183, 115, 255]);
		PaintRect(view, boxX + 5, boxY + 9, boxX + 7, boxY + 30, [100, 72, 44, 255]);
	}
	PaintRect(view, left + 7, top + 17, left + 27, bottom - 17, [51, 79, 86, 255]);
	PaintRect(view, right - 27, top + 17, right - 7, bottom - 17, [51, 79, 86, 255]);
	PaintRect(view, left + 4, top + 43, left + 9, top + 87, [146, 160, 159, 255]);
	PaintRect(view, right - 9, top + 43, right - 4, top + 87, [146, 160, 159, 255]);
	PaintRect(view, right - 8, bottom + 4, right + 10, bottom + 34, [33, 65, 74, 255]);
	PaintRect(view, right - 2, bottom + 8, right + 4, bottom + 30, [88, 135, 143, 255]);

	PaintRect(view, 120, 400, 132, 408, [83, 220, 150, 255]);
	PaintSmallText(view, 145, 397, [97, 137, 144, 255], "FEED OK");
	PaintRect(view, 315, 400, 327, 408, [83, 220, 150, 255]);
	PaintSmallText(view, 340, 397, [97, 137, 144, 255], "JAM CLEAR");
	PaintRect(view, 510, 400, 522, 408, [83, 220, 150, 255]);
	PaintSmallText(view, 535, 397, [97, 137, 144, 255], "TRACK OK");
}

function PaintReadout(view, x, y, width, label, value, accent)
{
	PaintRect(view, x, y, x + width, y + 76, [8, 22, 29, 230]);
	PaintRect(view, x, y, x + 4, y + 76, accent);
	PaintSmallText(view, x + 16, y + 10, COLOR_DIM, label);
	PaintText(view, x + 16, y + 34, [218, 237, 232, 255], value);
}

function PaintTelemetry(view)
{
	PaintPanel(view, 805, 112, 1515, 472);
	PaintText(view, 830, 130, COLOR_ACCENT, "LIVE PROCESS DATA");
	PaintReadout(view, 830, 180, 310, "BELT SPEED", ActualSpeed.tostring() + " %", COLOR_ACCENT);
	PaintReadout(view, 1165, 180, 320, "MOTOR CURRENT", (MotorCurrent.tofloat() / 10.0).tostring() + " A", [104, 180, 240, 255]);
	PaintReadout(view, 830, 270, 310, "THROUGHPUT", Throughput.tostring() + " /HOUR", [240, 190, 90, 255]);
	PaintReadout(view, 1165, 270, 320, "MOTOR TEMP", MotorTemperature.tostring() + " C", [240, 130, 110, 255]);
	PaintSmallText(view, 830, 378, COLOR_DIM, "BELT LOAD");
	PaintRect(view, 1245, 382, 1257, 390, [83, 220, 150, 255]);
	PaintSmallText(view, 1280, 378, [83, 220, 150, 255], "PLC ONLINE");
	PaintRect(view, 830, 406, 1490, 420, [18, 40, 52, 255]);
	PaintRect(view, 830, 406, 830 + 660.0 * BeltLoad / 100.0, 420,
		BeltLoad > 85 ? [235, 117, 75, 255] : [83, 220, 150, 255]);
	PaintSmallText(view, 830, 430, COLOR_DIM, "TENSION " + BeltTension.tostring() + "%");
	PaintSmallText(view, 1170, 430, COLOR_DIM, "SCANNED " + PackageCount.tostring());
}

function PaintSpeedControl(view)
{
	local nDisplayFraction = 0;
	if ( SpeedUnc <= 100 )
		nDisplayFraction = SpeedUnc / 2;
	else
		nDisplayFraction = pow( SpeedUnc + 150, 0.833 ) / 2;
	
	PaintPanel(view, 85, 492, 1515, 755);
	PaintText(view, 112, 512, COLOR_ACCENT, "CONVEYOR SPEED CONTROL");
	PaintSmallText(view, 1120, 520, COLOR_DIM, "SETPOINT  " + SpeedUnc.tostring() + " %");
	PaintSmallText(view, 148, 569, COLOR_DIM, "STOP");
	PaintSmallText(view, 740, 569, COLOR_DIM, "SAFE");
	PaintRect(view, SLIDER_X, SLIDER_Y, SLIDER_X + SLIDER_W, SLIDER_Y + 12, [18, 40, 52, 255]);
	PaintRect(view, SLIDER_X, SLIDER_Y, SLIDER_X + SLIDER_W * nDisplayFraction.tofloat() / 100.0, SLIDER_Y + 12,
		nDisplayFraction >= 40 ? [155 + nDisplayFraction, 230 - nDisplayFraction * 2, 100 - nDisplayFraction, 255] : [61, 163, 157, 255]);
	for (local tick = 0; tick <= 10; tick++) {
		local tx = SLIDER_X + SLIDER_W * tick / 10.0;
		PaintRect(view, tx - 1, SLIDER_Y - 9, tx + 1, SLIDER_Y + 21, [175, 214, 207, 210]);
	}
	local knobX = SLIDER_X + SLIDER_W * nDisplayFraction.tofloat() / 100.0;
	PaintRect(view, knobX - 15, SLIDER_Y - 16, knobX + 15, SLIDER_Y + 29, [0, 0, 0, 170]);
	PaintRect(view, knobX - 11, SLIDER_Y - 19, knobX + 11, SLIDER_Y + 26,
		nDisplayFraction >= 40 ? [155 + nDisplayFraction, 230 - nDisplayFraction * 2, 100 - nDisplayFraction, 255] : COLOR_ACCENT);
	PaintSmallText(view, 150, 681, COLOR_DIM, "0%");
	PaintSmallText(view, 740, 681, COLOR_DIM, "100%");
	//PaintSmallText(view, 610, 681, [97, 137, 144, 255], "DRAG SLIDER TO ADJUST DRIVE SPEED");
	
	if ( SpeedUnc != Speed )
		PaintRect(view, CONFIRM_X, CONFIRM_Y, CONFIRM_X + CONFIRM_W, CONFIRM_Y + CONFIRM_H, bHoverConfirm ? [55, 140, 55, 255] : [30, 75, 30, 255]);
	else
		PaintRect(view, CONFIRM_X, CONFIRM_Y, CONFIRM_X + CONFIRM_W, CONFIRM_Y + CONFIRM_H, [55, 55, 55, 255]);
	
	PaintRect(view, CONFIRM_X, CONFIRM_Y, CONFIRM_X + CONFIRM_W, CONFIRM_Y + 2, [75, 190, 70, 255]);
	PaintSmallText(view, CONFIRM_X + 8, CONFIRM_Y + 12,
		Phase == "complete" ? [135, 145, 150, 255] : [215, 255, 215, 255], "APPLY");
}

function PaintFooter(view)
{
	PaintRect(view, 85, 779, 1515, 822, [8, 22, 29, 230]);
	PaintRect(view, 85, 779, 1515, 781, COLOR_PANEL_BORDER);
	PaintSmallText(view, 110, 794, COLOR_DIM, "LINE C-04");
	PaintSmallText(view, 390, 794, bSafetyOn ? [83, 220, 150, 255] : [220, 83, 50, 255], bSafetyOn ? "SAFETY OK" : "SAFETY OFF");
	PaintSmallText(view, 690, 794, [83, 220, 150, 255], "E-STOP OK");
	PaintSmallText(view, 990, 794, COLOR_DIM, "TOTAL " + PackageCount.tostring());
	PaintSmallText(view, 1300, 794, COLOR_DIM, "SIM DATA");
}

function PaintCompletion(view)
{
	PaintRect(view, 420, 375, 1180, 525, [8, 45, 42, 250]);
	PaintRect(view, 420, 375, 1180, 379, [83, 220, 150, 255]);
	PaintRect(view, 420, 521, 1180, 525, [83, 220, 150, 255]);
	PaintCenteredText(view, 800, 425, COLOR_ACCENT, "CONVEYOR AT MAXIMUM");
	PaintCenteredText(view, 800, 475, [160, 220, 195, 255], "LINE C-04 SPEED LIMIT REACHED");
}

function Paint()
{
	UpdateFromServer();
	UpdateBeltAnimation();
	local view = GetDesignView();
	PaintBackground(view);
	PaintHeader(view);
	PaintBelt(view);
	PaintTelemetry(view);
	PaintSpeedControl(view);
	PaintFooter(view);
	if (Phase == "complete") PaintCompletion(view);
}

function UpdateFromServer()
{
	local packet = self.GetString(0);
	if (packet == "") return;
	local fields = split(packet, "|");
	if (fields.len() < 9) return;
	Phase = fields[0];
	Speed = fields[1].tointeger();
	ActualSpeed = fields[2].tointeger();
	MotorCurrent = fields[3].tointeger();
	BeltLoad = fields[4].tointeger();
	MotorTemperature = fields[5].tointeger();
	Throughput = fields[6].tointeger();
	BeltTension = fields[7].tointeger();
	PackageCount = fields[8].tointeger();
	SpeedUnc = fields[9].tointeger();
	bSafetyOn = fields[10].tointeger();
}

function UpdateBeltAnimation()
{
	local now = Time();
	if (!bAnimationInitialized) {
		VisualSpeed = ActualSpeed.tofloat();
		LastAnimationTime = now;
		bAnimationInitialized = true;
		return;
	}
	local dt = now - LastAnimationTime;
	if (dt < 0.0) dt = 0.0;
	if (dt > 0.1) dt = 0.1;
	LastAnimationTime = now;
	local blend = dt * 5.0;
	if (blend > 1.0) blend = 1.0;
	VisualSpeed += (ActualSpeed.tofloat() - VisualSpeed) * blend;
	BeltTravel -= VisualSpeed * dt * 1.4;
	PackageTravel -= VisualSpeed * dt * 1.4;
	while (BeltTravel >= 594.0) BeltTravel -= 594.0;
	while (PackageTravel < 0.0) PackageTravel += 520.0;
	while (PackageTravel >= 520.0) PackageTravel -= 520.0;
}

function Control(table)
{
	local view = GetDesignView();
	local mouseX = ("mouse_x" in table) ? table["mouse_x"].tofloat() : 0.0;
	local mouseY = ("mouse_y" in table) ? table["mouse_y"].tofloat() : 0.0;
	local designX = (mouseX - view[0]) / view[2] * DESIGN_W;
	local designY = (mouseY - view[1]) / view[3] * DESIGN_H;
	local left = ("mouse_left" in table) && table["mouse_left"];
	local pressed = left && !bLeftMouseDown;
	bLeftMouseDown = left;
	bHoverReset = Phase != "complete" && designX >= RESET_X && designX <= RESET_X + RESET_W &&
		designY >= RESET_Y && designY <= RESET_Y + RESET_H;
	bHoverConfirm = Phase != "complete" && designX >= CONFIRM_X && designX <= CONFIRM_X + CONFIRM_W &&
		designY >= CONFIRM_Y && designY <= CONFIRM_Y + CONFIRM_H;
	local bHoverSafety = Phase != "complete" && designX >= SAFETY_X && designX <= SAFETY_X + SAFETY_W &&
		designY >= SAFETY_Y && designY <= SAFETY_Y + SAFETY_H;
	if (!left) bDragging = false;
	if (Phase != "running") return;
	if (pressed && bHoverReset) {
		self.SendInput(INPUT_RESET);
		bDragging = false;
		return;
	}
	if (pressed && bHoverConfirm) {
		self.SendInput(INPUT_CONFIRM_SPEED);
		bDragging = false;
		return;
	}
	if (pressed && bHoverSafety) {
		self.SendInput(INPUT_TOGGLE_SAFETY);
		bDragging = false;
		return;
	}
	if (pressed && designY >= SLIDER_Y - 32 && designY <= SLIDER_Y + 42 &&
		designX >= SLIDER_X - 20 && designX <= SLIDER_X + SLIDER_W + 20)
		bDragging = true;
	if (!bDragging || !left) return;
	local value = (designX - SLIDER_X) / SLIDER_W;
	if (value < 0.0) value = 0.0;
	if ( bSafetyOn && value > 0.5 )	value = 0.5;
	if ( value > 1.0 ) value = 1.0;
	local newSpeed = 0;
	if ( value <= 0.5 )	newSpeed = ( value * 200.0 ).tointeger();
	else newSpeed = pow( value * 200.0, 1.2 ) - 150.0;
	
	self.SendInput(INPUT_SET_SPEED + newSpeed);
}

function OnUpdate()
{
	self.ForceSync();
	UpdateFromServer();
}
