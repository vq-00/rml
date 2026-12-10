FONT_DEFAULTLARGE <- self.LookupFont("DefaultLarge");
FONT_SMALL <- self.LookupFont("DefaultSmall");

const DESIGN_W = 1600.0;
const DESIGN_H = 900.0;
const MAP_TILE_COUNT = 10;
const MAP_X = 100.0;
const MAP_Y = 210.0;
const MAP_CELL_W = 80.0;
const MAP_CELL_H = 60.0;
MAP_WIDTH <- MAP_CELL_W * MAP_TILE_COUNT;
MAP_HEIGHT <- MAP_CELL_H * MAP_TILE_COUNT;
const BASE64_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
USE_VTF <- false;
LAST_CLIENT_YAW <- -9999.0;
MAP_DRAW_ROTATION <- 0;

TileTextures <- [
	self.LookupTexture("rml/minimap/empty"),
	self.LookupTexture("rml/minimap/bgdeco"),
	self.LookupTexture("rml/minimap/start"),
	self.LookupTexture("rml/minimap/straight"),
	self.LookupTexture("rml/minimap/turn"),
	self.LookupTexture("rml/minimap/end"),
	self.LookupTexture("rml/minimap/branchstart"),
	self.LookupTexture("rml/minimap/branchend")
];

AlphabetIndex <- {};
for (local i = 0; i < BASE64_ALPHABET.len(); i++)
	AlphabetIndex[BASE64_ALPHABET[i].tochar()] <- i;

function GetDesignView()
{
	local width = ScreenHeight().tofloat() * 0.65 * 1024.0 / 768.0;
	local height = ScreenHeight().tofloat() * 0.65;
	return [0.0, 0.0, width, height];
}

function X(view, value) { return view[0] + value / DESIGN_W * view[2]; }
function Y(view, value) { return view[1] + value / DESIGN_H * view[3]; }

function RotateMapPoint(view, x, y)
{
	if (MAP_DRAW_ROTATION == 0) return [x, y];
	local centerX = X(view, MAP_X + MAP_WIDTH * 0.5);
	local centerY = Y(view, MAP_Y + MAP_HEIGHT * 0.5);
	local dx = x - centerX, dy = y - centerY;
	if (MAP_DRAW_ROTATION == 1) return [centerX - dy, centerY + dx];
	if (MAP_DRAW_ROTATION == 2) return [centerX - dx, centerY - dy];
	return [centerX + dy, centerY - dx];
}

function PaintRect(view, x0, y0, x1, y1, color)
{
	local left = X(view, x0), top = Y(view, y0);
	local right = X(view, x1), bottom = Y(view, y1);
	if (MAP_DRAW_ROTATION != 0)
	{
		local center = RotateMapPoint(view, (left + right) * 0.5, (top + bottom) * 0.5);
		local width = right - left, height = bottom - top;
		if (MAP_DRAW_ROTATION % 2 != 0)
		{
			local swap = width;
			width = height;
			height = swap;
		}
		left = center[0] - width * 0.5;
		right = center[0] + width * 0.5;
		top = center[1] - height * 0.5;
		bottom = center[1] + height * 0.5;
	}
	self.PaintRectangle(left, top, right, bottom, color[0], color[1], color[2], color[3]);
}

function PaintMapRectFixed(view, x0, y0, x1, y1, color)
{
	local left = X(view, x0), top = Y(view, y0);
	local right = X(view, x1), bottom = Y(view, y1);
	local center = RotateMapPoint(view, (left + right) * 0.5, (top + bottom) * 0.5);
	local width = right - left, height = bottom - top;
	self.PaintRectangle(center[0] - width * 0.5, center[1] - height * 0.5,
		center[0] + width * 0.5, center[1] + height * 0.5,
		color[0], color[1], color[2], color[3]);
}

function PaintMapSquare(view, cx, cy, halfSize, color)
{
	local center = RotateMapPoint(view, X(view, cx), Y(view, cy));
	local sizeX = X(view, cx + halfSize) - X(view, cx - halfSize);
	local sizeY = Y(view, cy + halfSize) - Y(view, cy - halfSize);
	local side = (sizeX + sizeY) * 0.5;
	self.PaintRectangle(center[0] - side * 0.5, center[1] - side * 0.5,
		center[0] + side * 0.5, center[1] + side * 0.5,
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
	local width = self.GetTextWide(FONT_DEFAULTLARGE, text);
	local height = self.GetFontTall(FONT_DEFAULTLARGE);
	self.PaintText(X(view, cx) - width * 0.5, Y(view, cy) - height * 0.5,
		color[0], color[1], color[2], color[3], FONT_DEFAULTLARGE, text);
}

function PaintPanel(view, x0, y0, x1, y1)
{
	PaintRect(view, x0 - 8, y0 + 7, x1 + 8, y1 + 9, [0, 0, 0, 145]);
	PaintRect(view, x0 - 3, y0 - 3, x1 + 3, y1 + 3, [20, 57, 65, 230]);
	PaintRect(view, x0, y0, x1, y1, [5, 13, 21, 248]);
	PaintRect(view, x0, y0, x1, y0 + 3, [61, 163, 157, 220]);
	PaintRect(view, x0, y1 - 3, x1, y1, [61, 163, 157, 220]);
	PaintRect(view, x0, y0, x0 + 3, y1, [61, 163, 157, 220]);
	PaintRect(view, x1 - 3, y0, x1, y1, [61, 163, 157, 220]);
}

function DecodeCell(data, index)
{
	local high = AlphabetIndex[data[index * 2].tochar()];
	local low = AlphabetIndex[data[index * 2 + 1].tochar()];
	local packed = high * 4 + (low & 3);
	return [(packed / 32).tointeger(), (packed % 32) * 11.25];
}

function PaintCellBase(view, x, y, type)
{
	local fill = [8, 22, 30, 255];
	if (type == 1) fill = [13, 30, 36, 255];
	else if (type >= 2) fill = [15, 33, 40, 255];
	PaintMapRectFixed(view, x + 2, y + 2, x + MAP_CELL_W - 2, y + MAP_CELL_H - 2, fill);
}

function PaintPathArm(view, cx, cy, edgeX, edgeY, horizontal)
{
	if (horizontal)
	{
		local left = cx, right = edgeX;
		if (right < left) { local swap = left; left = right; right = swap; }
		PaintRect(view, left, cy - 7, right, cy + 7, [115, 150, 153, 255]);
	}
	else
	{
		local top = cy, bottom = edgeY;
		if (bottom < top) { local swap = top; top = bottom; bottom = swap; }
		PaintRect(view, cx - 7, top, cx + 7, bottom, [115, 150, 153, 255]);
	}
}

function PaintTilePath(view, x, y, type, angle)
{
	if (type < 2) return;
	local cx = x + MAP_CELL_W * 0.5, cy = y + MAP_CELL_H * 0.5;
	local turns = ((angle / 90.0 + 0.5).tointeger()) % 4;
	local directions = [];
	if (type == 2) directions = [2];
	else if (type == 3) directions = [0, 2];
	else if (type == 4) directions = [2, 3];
	else if (type == 5 || type == 7) directions = [2];
	else if (type == 6) directions = [0, 2, 3];

	for (local i = 0; i < directions.len(); i++)
	{
		local direction = (directions[i] - turns + 4) % 4;
		if (direction == 0) PaintPathArm(view, cx, cy, cx, y + 1, false);
		else if (direction == 1) PaintPathArm(view, cx, cy, x + MAP_CELL_W - 1, cy, true);
		else if (direction == 2) PaintPathArm(view, cx, cy, cx, y + MAP_CELL_H - 1, false);
		else PaintPathArm(view, cx, cy, x + 1, cy, true);
	}

	PaintMapSquare(view, cx, cy, 9, [70, 111, 119, 255]);
	PaintMapSquare(view, cx, cy, 5, [169, 205, 200, 255]);
	if (type == 2 || type == 5 || type == 7)
		PaintMapSquare(view, cx, cy, 13,
			type == 2 ? [104, 241, 220, 255] : (type == 5 ? [245, 95, 96, 255] : [190, 140, 240, 255]));
}

function PaintTileTexture(view, x, y, type, tileAngle)
{
	local left = X(view, x), top = Y(view, y);
	local right = X(view, x + MAP_CELL_W), bottom = Y(view, y + MAP_CELL_H);
	local center = RotateMapPoint(view, (left + right) * 0.5, (top + bottom) * 0.5);
	local width = right - left, height = bottom - top;
	self.PaintTexturedRectangleAdvanced({
		x0 = center[0] - width * 0.5,
		y0 = center[1] - height * 0.5,
		x1 = center[0] + width * 0.5,
		y1 = center[1] + height * 0.5,
		angle = -tileAngle - MAP_DRAW_ROTATION * 90.0,
		texture = TileTextures[type]
	});
}

function PaintLayout(view, data)
{
	if (data.len() < MAP_TILE_COUNT * MAP_TILE_COUNT * 2) return;
	for (local row = 0; row < MAP_TILE_COUNT; row++)
	{
		for (local col = 0; col < MAP_TILE_COUNT; col++)
		{
			local cell = DecodeCell(data, row * MAP_TILE_COUNT + col);
			local x = MAP_X + col * MAP_CELL_W;
			local y = MAP_Y + row * MAP_CELL_H;
			if (USE_VTF)
				PaintTileTexture(view, x, y, cell[0], cell[1]);
			else
			{
				PaintCellBase(view, x, y, cell[0]);
				PaintTilePath(view, x, y, cell[0], cell[1]);
			}
		}
	}

	for (local i = 0; i <= MAP_TILE_COUNT; i++)
	{
		local lineX = MAP_X + i * MAP_CELL_W;
		local lineY = MAP_Y + i * MAP_CELL_H;
		PaintRect(view, lineX - 1, MAP_Y, lineX + 1, MAP_Y + MAP_HEIGHT, [43, 74, 83, 190]);
		PaintRect(view, MAP_X, lineY - 1, MAP_X + MAP_WIDTH, lineY + 1, [43, 74, 83, 190]);
	}
}

function PaintMarine(view, origin)
{
	local gridX = (origin.x + 6400.0) / 1280.0;
	local gridY = (6400.0 - origin.y) / 1280.0;
	if (gridX < 0.0 || gridX > MAP_TILE_COUNT || gridY < 0.0 || gridY > MAP_TILE_COUNT)
		return;

	local col = gridX.tointeger();
	local row = gridY.tointeger();
	if (col >= MAP_TILE_COUNT) col = MAP_TILE_COUNT - 1;
	if (row >= MAP_TILE_COUNT) row = MAP_TILE_COUNT - 1;
	local x = MAP_X + (col + 0.5) * MAP_CELL_W;
	local y = MAP_Y + (row + 0.5) * MAP_CELL_H;
	local pulse = (sin(Time() * 4.0) + 1.0) * 0.5;
	local size = 17.0 + pulse * 5.0;
	local glowAlpha = 55 + (150.0 * pulse).tointeger();
	local markerAlpha = 110 + (145.0 * pulse).tointeger();
	PaintMapSquare(view, x, y, size, [255, 156, 56, glowAlpha]);
	PaintMapSquare(view, x, y, size * 0.5 + 2, [0, 0, 0, 255]);
	PaintMapSquare(view, x, y, size * 0.5, [255, 156, 56, markerAlpha]);
}

function PaintActiveMarine(view, marine)
{
	if (!marine || !marine.IsValid()) return;
	PaintMarine(view, marine.GetOrigin());
}

function GetMapRotation(yaw)
{
	local deltaYaw = yaw - 90.0;
	while (deltaYaw > 180.0) deltaYaw -= 360.0;
	while (deltaYaw < -180.0) deltaYaw += 360.0;
	local turns = (deltaYaw / 90.0 + (deltaYaw >= 0.0 ? 0.5 : -0.5)).tointeger();
	local rotation = turns % 4;
	if (rotation < 0) rotation += 4;
	return rotation;
}

function PaintLegend(view)
{
	PaintPanel(view, 940, 190, 1490, 790);
	PaintText(view, 980, 225, [104, 241, 220, 255], "MAP LEGEND");
	PaintRect(view, 985, 290, 1005, 310, [255, 156, 56, 255]);
	PaintSmallText(view, 1030, 291, [190, 225, 228, 255], "CURRENT MARINE");
	PaintRect(view, 985, 340, 1005, 360, [104, 241, 220, 255]);
	PaintSmallText(view, 1030, 341, [190, 225, 228, 255], "START TILE");
	PaintRect(view, 985, 390, 1005, 410, [190, 140, 240, 255]);
	PaintSmallText(view, 1030, 391, [190, 225, 228, 255], "OBJECTIVE");
	PaintRect(view, 985, 440, 1005, 460, [245, 95, 96, 255]);
	PaintSmallText(view, 1030, 441, [190, 225, 228, 255], "END TILE");
	PaintRect(view, 980, 490, 1450, 492, [61, 163, 157, 140]);
}

function Paint()
{
	MAP_DRAW_ROTATION = 0;
	local view = GetDesignView();
	local activeMarine = self.GetInteracter();
	local packet = self.GetString(0);
	local separator = packet.find("|");
	local state = separator < 0 ? packet : packet.slice(0, separator);
	local yaw = separator < 0 ? 90.0 : packet.slice(separator + 1).tofloat();
	local rotation = GetMapRotation(yaw);
	if (yaw != LAST_CLIENT_YAW)
	{
		printl("client yaw = " + yaw + ", rotation = " + rotation);
		LAST_CLIENT_YAW = yaw;
	}
	PaintRect(view, 0, 0, DESIGN_W, DESIGN_H, [4, 12, 19, 250]);
	PaintPanel(view, 65, 55, 1535, 845);
	PaintText(view, 100, 82, [104, 241, 220, 255], "FACILITY GRID");
	PaintRect(view, 95, 155, 1505, 157, [61, 163, 157, 180]);

	MAP_DRAW_ROTATION = 0;
	PaintPanel(view, 80, 175, 920, 835);
	MAP_DRAW_ROTATION = rotation;
	PaintLayout(view, state);
	PaintActiveMarine(view, activeMarine);
	MAP_DRAW_ROTATION = 0;
	PaintRect(view, MAP_X - 3, MAP_Y - 3, MAP_X + MAP_WIDTH + 3, MAP_Y + 2, [61, 163, 157, 255]);
	PaintRect(view, MAP_X - 3, MAP_Y + MAP_HEIGHT - 2, MAP_X + MAP_WIDTH + 3,
		MAP_Y + MAP_HEIGHT + 3, [61, 163, 157, 255]);
	PaintRect(view, MAP_X - 3, MAP_Y - 3, MAP_X + 2, MAP_Y + MAP_HEIGHT + 3, [61, 163, 157, 255]);
	PaintRect(view, MAP_X + MAP_WIDTH - 2, MAP_Y - 3, MAP_X + MAP_WIDTH + 3,
		MAP_Y + MAP_HEIGHT + 3, [61, 163, 157, 255]);
	PaintLegend(view);
}

function Control(table)
{
}

function OnUpdate()
{
	self.ForceSync();
}
