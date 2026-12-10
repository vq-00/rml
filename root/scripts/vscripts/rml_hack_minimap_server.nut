function Input( nInput )
{
}

function MinimapThink()
{
	local marine = self.GetInteracter();
	if (marine && marine.IsValid())
	{
		local hPlayer = marine.GetCommander();
		if (hPlayer && hPlayer.IsValid())
		{
			local yaw = NetProps.GetPropFloat(hPlayer, "m_flMovementAxisYaw");
			while (yaw < 0.0) yaw += 360.0;
			while (yaw >= 360.0) yaw -= 360.0;
			SetState(yaw.tointeger());
		}
	}

	return 0.05;
}

function SetState(yaw)
{
	local state = self.GetString(0);
	local separator = state.find("|");
	local layout = separator < 0 ? state : state.slice(0, separator);
	if (layout.len() != 200)
		return;

	local packet = layout + "|" + yaw.tostring();
	if (packet != state)
	{
		printl("server yaw sent = " + yaw);
		self.SetString(0, packet);
	}
}

AddThinkToEnt(self, "MinimapThink");
