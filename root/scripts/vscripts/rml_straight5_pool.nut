function DestroyAcidPool() {
    if( RandomInt(0,1) )
    { 
        local hEnvSplash = null; 
        while (hEnvSplash = Entities.FindByClassnameWithin(hEnvSplash, "env_splash", self.GetOrigin(), 128.0))
        { 
            hEnvSplash.Destroy();
        } 
        //Entities.FindByClassnameNearest("prop_dynamic", self.GetOrigin(), 32.0).Destroy(); // ?
        self.Destroy(); 
    }
}