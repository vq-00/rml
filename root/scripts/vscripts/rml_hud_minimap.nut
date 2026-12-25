const RML_MAP_TILE_COUNT = 10;
const RML_MAP_WORLD_MIN = -6400.0;
const RML_BASE64_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
const RML_MAP_ZOOM_CELLS = 5.5;
RML_CLIP_ACTIVE <- false;
RML_CLIP_X0 <- 0.0;
RML_CLIP_Y0 <- 0.0;
RML_CLIP_X1 <- 0.0;
RML_CLIP_Y1 <- 0.0;

RML_MAP_ALPHABET_INDEX <- {};
for ( local i = 0; i < RML_BASE64_ALPHABET.len(); i++ )
	RML_MAP_ALPHABET_INDEX[RML_BASE64_ALPHABET[i].tochar()] <- i;
	
FONT_SEED <- self.LookupFont("DefaultSmall");

function RmlDecodeMapCell( data, index )
{
	local high = RML_MAP_ALPHABET_INDEX[data[index * 2].tochar()];
	local low = RML_MAP_ALPHABET_INDEX[data[index * 2 + 1].tochar()];
	local packed = high * 4 + ( low & 3 );
	return [ ( packed / 32 ).tointeger(), ( packed % 32 ) * 11.25 ];
}

function RmlGetMapRotation( yaw )
{
	local deltaYaw = yaw - 90.0;
	while ( deltaYaw > 180.0 ) deltaYaw -= 360.0;
	while ( deltaYaw < -180.0 ) deltaYaw += 360.0;
	local turns = ( deltaYaw / 90.0 + ( deltaYaw >= 0.0 ? 0.5 : -0.5 ) ).tointeger();
	local rotation = turns % 4;
	if ( rotation < 0 ) rotation += 4;
	return rotation;
}

function RmlRotateMapOffset( dx, dy, rotation )
{
	if ( rotation == 1 ) return [ -dy, dx ];
	if ( rotation == 2 ) return [ -dx, -dy ];
	if ( rotation == 3 ) return [ dy, -dx ];
	return [ dx, dy ];
}

function RmlPaintRect( x0, y0, x1, y1, color )
{
	if ( RML_CLIP_ACTIVE )
	{
		if ( x1 < x0 )
		{
			local swap = x0;
			x0 = x1;
			x1 = swap;
		}
		if ( y1 < y0 )
		{
			local swap = y0;
			y0 = y1;
			y1 = swap;
		}
		x0 = x0 > RML_CLIP_X0 ? x0 : RML_CLIP_X0;
		y0 = y0 > RML_CLIP_Y0 ? y0 : RML_CLIP_Y0;
		x1 = x1 < RML_CLIP_X1 ? x1 : RML_CLIP_X1;
		y1 = y1 < RML_CLIP_Y1 ? y1 : RML_CLIP_Y1;
		if ( x1 <= x0 || y1 <= y0 )
			return;
	}
	self.PaintRectangle( x0, y0, x1, y1,
		color[0], color[1], color[2], color[3] );
}

function RmlPaintLine( x0, y0, x1, y1, thickness, color )
{
	if ( fabs( x1 - x0 ) >= fabs( y1 - y0 ) )
	{
		local left = x0, right = x1;
		if ( right < left )
		{
			local swap = left;
			left = right;
			right = swap;
		}
		RmlPaintRect( left, ( y0 + y1 ) * 0.5 - thickness,
			right, ( y0 + y1 ) * 0.5 + thickness, color );
	}
	else
	{
		local top = y0, bottom = y1;
		if ( bottom < top )
		{
			local swap = top;
			top = bottom;
			bottom = swap;
		}
		RmlPaintRect( ( x0 + x1 ) * 0.5 - thickness, top,
			( x0 + x1 ) * 0.5 + thickness, bottom, color );
	}
}

function RmlPaintMapArm( cx, cy, edgeX, edgeY, horizontal, color )
{
	if ( horizontal )
	{
		local left = cx, right = edgeX;
		if ( right < left )
		{
			local swap = left;
			left = right;
			right = swap;
		}
		RmlPaintRect( left, cy - 1.5, right, cy + 1.5, color );
	}
	else
	{
		local top = cy, bottom = edgeY;
		if ( bottom < top )
		{
			local swap = top;
			top = bottom;
			bottom = swap;
		}
		RmlPaintRect( cx - 1.5, top, cx + 1.5, bottom, color );
	}
}

function RmlPaintMapTile( cx, cy, cellSize, type, angle, rotation )
{
	local fill = [8, 22, 30, 255];
	if ( type == 1 ) fill = [13, 30, 36, 255];
	else if ( type >= 2 ) fill = [15, 33, 40, 255];
	RmlPaintRect( cx - cellSize * 0.5 + 1, cy - cellSize * 0.5 + 1,
		cx + cellSize * 0.5 - 1, cy + cellSize * 0.5 - 1, fill );

	if ( type < 2 ) return;

	local turns = ( ( angle / 90.0 + 0.5 ).tointeger() ) % 4;
	if ( turns < 0 ) turns += 4;
	local directions = [];
	if ( type == 2 ) directions = [2];
	else if ( type == 3 ) directions = [0, 2];
	else if ( type == 4 ) directions = [2, 3];
	else if ( type == 5 || type == 7 ) directions = [2];
	else if ( type == 6 ) directions = [0, 2, 3];

	local armColor = [115, 150, 153, 255];
	foreach ( directionBase in directions )
	{
		local direction = ( directionBase - turns + 4 ) % 4;
		direction = ( direction + rotation ) % 4;
		if ( direction == 0 )
			RmlPaintMapArm( cx, cy, cx, cy - cellSize * 0.5, false, armColor );
		else if ( direction == 1 )
			RmlPaintMapArm( cx, cy, cx + cellSize * 0.5, cy, true, armColor );
		else if ( direction == 2 )
			RmlPaintMapArm( cx, cy, cx, cy + cellSize * 0.5, false, armColor );
		else
			RmlPaintMapArm( cx, cy, cx - cellSize * 0.5, cy, true, armColor );
	}

	local markerSize = cellSize * 0.18;
	RmlPaintRect( cx - markerSize, cy - markerSize,
		cx + markerSize, cy + markerSize, [70, 111, 119, 255] );
	RmlPaintRect( cx - markerSize * 0.55, cy - markerSize * 0.55,
		cx + markerSize * 0.55, cy + markerSize * 0.55, [169, 205, 200, 255] );

	if ( type == 2 )
		RmlPaintRect( cx - markerSize * 1.45, cy - markerSize * 1.45,
			cx + markerSize * 1.45, cy + markerSize * 1.45, [104, 241, 220, 255] );
	else if ( type == 5 )
		RmlPaintRect( cx - markerSize * 1.45, cy - markerSize * 1.45,
			cx + markerSize * 1.45, cy + markerSize * 1.45, [245, 95, 96, 255] );
	else if ( type == 7 )
		RmlPaintRect( cx - markerSize * 1.45, cy - markerSize * 1.45,
			cx + markerSize * 1.45, cy + markerSize * 1.45, [190, 140, 240, 255] );
}

function RmlPaintMapBoard( viewSize, centerX, centerY, marineCol, marineRow, rotation, data )
{
	local x0 = centerX - viewSize * 0.5;
	local y0 = centerY - viewSize * 0.5;
	local x1 = centerX + viewSize * 0.5;
	local y1 = centerY + viewSize * 0.5;
	local cellSize = viewSize / RML_MAP_ZOOM_CELLS;

	RML_CLIP_ACTIVE = true;
	RML_CLIP_X0 = x0;
	RML_CLIP_Y0 = y0;
	RML_CLIP_X1 = x1;
	RML_CLIP_Y1 = y1;

	RmlPaintRect( x0 - 5, y0 - 5, x1 + 5, y1 + 5, [0, 0, 0, 180] );
	RmlPaintRect( x0 - 2, y0 - 2, x1 + 2, y1 + 2, [20, 57, 65, 230] );
	RmlPaintRect( x0, y0, x1, y1, [5, 13, 21, 248] );

	for ( local row = 0; row < RML_MAP_TILE_COUNT; row++ )
	{
		for ( local col = 0; col < RML_MAP_TILE_COUNT; col++ )
		{
			local dx = ( col + 0.5 - marineCol ) * cellSize;
			local dy = ( row + 0.5 - marineRow ) * cellSize;
			local rotated = RmlRotateMapOffset( dx, dy, rotation );
			local cx = centerX + rotated[0];
			local cy = centerY + rotated[1];
			if ( cx + cellSize * 0.5 < x0 || cx - cellSize * 0.5 > x1 ||
				cy + cellSize * 0.5 < y0 || cy - cellSize * 0.5 > y1 )
				continue;

			local cell = RmlDecodeMapCell( data, row * RML_MAP_TILE_COUNT + col );
			RmlPaintMapTile( cx, cy, cellSize, cell[0], cell[1], rotation );
		}
	}

	for ( local i = 0; i <= RML_MAP_TILE_COUNT; i++ )
	{
		local verticalX = ( i - marineCol ) * cellSize;
		local topOffset = RmlRotateMapOffset( verticalX, -marineRow * cellSize, rotation );
		local bottomOffset = RmlRotateMapOffset( verticalX, ( RML_MAP_TILE_COUNT - marineRow ) * cellSize, rotation );
		RmlPaintLine(
			centerX + topOffset[0], centerY + topOffset[1],
			centerX + bottomOffset[0], centerY + bottomOffset[1],
			0.5, [43, 74, 83, 190]
		);

		local horizontalY = ( i - marineRow ) * cellSize;
		local leftOffset = RmlRotateMapOffset( -marineCol * cellSize, horizontalY, rotation );
		local rightOffset = RmlRotateMapOffset( ( RML_MAP_TILE_COUNT - marineCol ) * cellSize, horizontalY, rotation );
		RmlPaintLine(
			centerX + leftOffset[0], centerY + leftOffset[1],
			centerX + rightOffset[0], centerY + rightOffset[1],
			0.5, [43, 74, 83, 190]
		);
	}

	RmlPaintRect( x0, y0, x1, y0 + 2, [61, 163, 157, 255] );
	RmlPaintRect( x0, y1 - 2, x1, y1, [61, 163, 157, 255] );
	RmlPaintRect( x0, y0, x0 + 2, y1, [61, 163, 157, 255] );
	RmlPaintRect( x1 - 2, y0, x1, y1, [61, 163, 157, 255] );
	RML_CLIP_ACTIVE = false;
}

function Paint()
{
	local activeMarine = self.GetEntity(0);
	if ( !activeMarine || !activeMarine.IsValid() )
		return;
	if ( activeMarine != GetLocalPlayer().GetViewNPC() )
		return;

	local data = self.GetString(0);
	if ( data.len() != 200 )
		return;

	local size = ScreenHeight() * 0.18;
	local x1 = ScreenWidth() - 12.0;
	local y1 = ScreenHeight() - 12.0;
	local x0 = x1 - size;
	local y0 = y1 - size;
	local centerX = ( x0 + x1 ) * 0.5;
	local centerY = ( y0 + y1 ) * 0.5;

	local rotation = RmlGetMapRotation( self.GetFloat(0) );
	local marineX = activeMarine.GetOrigin().x;
	local marineY = activeMarine.GetOrigin().y;
	local marineCol = ( marineX - RML_MAP_WORLD_MIN ) / 1280.0;
	local marineRow = ( RML_MAP_WORLD_MIN * -1.0 - marineY ) / 1280.0;
	if ( marineCol < 0.0 ) marineCol = 0.0;
	if ( marineCol > RML_MAP_TILE_COUNT ) marineCol = RML_MAP_TILE_COUNT;
	if ( marineRow < 0.0 ) marineRow = 0.0;
	if ( marineRow > RML_MAP_TILE_COUNT ) marineRow = RML_MAP_TILE_COUNT;
	RmlPaintMapBoard( size, centerX, centerY, marineCol, marineRow, rotation, data );
	
	self.PaintText( x0, y0 - size * 0.075 - 2, 255, 255, 255, 128, FONT_SEED, self.GetInt(0).tostring() );
}

