function OnGameplayStart()
{
	local strMinimapData = "";
	local hRoot = getroottable();
	if ( "BuildMinimapOverviewData" in hRoot )
		strMinimapData = hRoot["BuildMinimapOverviewData"]();

	local hMarine = null;
	while ( hMarine = Entities.FindByClassname( hMarine, "asw_marine" ) )
	{
		local hHud = Entities.CreateByClassname( "rd_hud_vscript" );
		hHud.__KeyValueFromString( "client_vscript", "rml_hud_minimap.nut" );
		hHud.Spawn();
		hHud.Activate();
		hHud.SetEntity( 0, hMarine );
		hHud.SetFloat( 0, 90.0 );
		if ( strMinimapData.len() == 200 )
			hHud.SetString( 0, strMinimapData );
		hMarine.GetScriptScope().hRmlHudMinimap <- hHud;
	}

	if ( strMinimapData.len() == 200 )
		AddThinkToEnt( self, "RmlHudMinimapThink" );
}

function RmlHudMinimapThink()
{
	local hMarine = null;
	while ( hMarine = Entities.FindByClassname( hMarine, "asw_marine" ) )
	{
		if ( !( "hRmlHudMinimap" in hMarine.GetScriptScope() ) )
			continue;

		local hPlayer = hMarine.GetCommander();
		if ( hPlayer && hPlayer.IsValid() )
		{
			local yaw = NetProps.GetPropFloat( hPlayer, "m_flMovementAxisYaw" );
			while ( yaw < 0.0 ) yaw += 360.0;
			while ( yaw >= 360.0 ) yaw -= 360.0;
			hMarine.GetScriptScope().hRmlHudMinimap.SetFloat( 0, yaw );
		}
	}

	return 0.05;
}
