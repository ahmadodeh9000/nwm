// @author : Ahmad Odeh
// null window manager (nwm) config file !
//

const u32 MOD := Mod1Mask;      // alt key
u8* TERMINAL  := "xterm";       // terminal (the default is xterm)
u8* LAUNCHER  := "dmenu_run";   // app launcher (the default is dmenu)
u8* BG_COLOR  := "#545456";

void config_keys() {
    bind(MOD                ,   XK_Return       , spawn_cmd ,   TERMINAL);
    bind(MOD                ,   XK_p            , spawn_cmd ,   LAUNCHER);
    bind(MOD                ,   XK_q            , kill_win  ,   null    );
    bind(MOD | ShiftMask    ,   XK_e            , quit      ,   null    );
}