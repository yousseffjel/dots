/* See LICENSE file for copyright and license details. */

/* appearance */
static const unsigned int borderpx  = 2;        /* border pixel of windows — sole separator in the edge-to-edge layout */
static const unsigned int snap      = 32;       /* snap pixel */
static const unsigned int windowsnap = 10;      /* snapwindows: pixels to another window's edge */
static const unsigned int systraypinning = 0;   /* 0: sloppy systray follows selected monitor, >0: pin systray to monitor X */
static const unsigned int systrayonleft = 0;    /* 0: systray in the right corner, >0: systray on left of status text */
static const unsigned int systrayspacing = 2;   /* systray spacing */
static const int systraypinningfailfirst = 1;   /* 1: if pinning fails, display systray on the first monitor, False: display systray on the last monitor*/
static const int showsystray        = 1;        /* 0 means no systray */
static const int showbar            = 1;        /* 0 means no bar */
static const int topbar             = 1;        /* 0 means bottom bar */
/* "Cascadia Code NF" is the family the vendored font (assets/fonts/) actually
 * registers — it is Microsoft's Nerd Font release, not the
 * ryanoasis/nerd-fonts patch that calls the same typeface "CaskaydiaCove
 * Nerd Font". The bar needs the Nerd glyph range for the status blocks, so
 * a wrong family here falls through fontconfig to plain monospace and every
 * icon renders as tofu. dwm walks the later entries, in order, for a
 * codepoint the first lacks. Noto Sans Arabic is named explicitly because
 * Cascadia has the base Arabic letters but not the presentation forms
 * (U+FE70-FEFF) bidi() shapes window titles into; leaving it to fontconfig's
 * per-glyph fallback picks whatever face ranks first, per glyph. */
static const char *fonts[]          = { "Cascadia Code NF:size=10", "Noto Sans Arabic:size=10", "monospace:size=10" };
static const char dmenufont[]       = "Cascadia Code NF:size=10";
static const char col_gray1[]       = "#222222";
static const char col_gray2[]       = "#444444";
static const char col_gray3[]       = "#bbbbbb";
static const char col_gray4[]       = "#eeeeee";
static const char col_cyan[]        = "#005577";
static const char col_focus[]       = "#5294e2"; /* focused-window border accent */
static const char *colors[][3]      = {
	/*               fg         bg         border    */
	[SchemeNorm] = { col_gray3, col_gray1, col_gray2 }, /* unfocused: recessive */
	[SchemeSel]  = { col_gray4, col_cyan,  col_focus }, /* focused: high-contrast accent */
};

/* X resources read at startup (xresources patch) — reload path is
 * restartsig (kill -HUP $(pidof dwm)), which re-execs dwm and so re-reads
 * these on the next xresupdate() call in main(), no in-place hot-reload
 * function needed here. */
static const XResPref resources[] = {
	/* name                    type     address */
	{ "dwm.normbgcolor",      STRING,  &colors[SchemeNorm][ColBg] },
	{ "dwm.normfgcolor",      STRING,  &colors[SchemeNorm][ColFg] },
	{ "dwm.normbordercolor",  STRING,  &colors[SchemeNorm][ColBorder] },
	{ "dwm.selbgcolor",       STRING,  &colors[SchemeSel][ColBg] },
	{ "dwm.selfgcolor",       STRING,  &colors[SchemeSel][ColFg] },
	{ "dwm.selbordercolor",   STRING,  &colors[SchemeSel][ColBorder] },
};

/* tagging */
static const char *tags[] = { "1", "2", "3", "4", "5", "6", "7", "8", "9" };

static const Rule rules[] = {
	/* xprop(1):
	 *	WM_CLASS(STRING) = instance, class
	 *	WM_NAME(STRING) = title
	 */
	/* Classes below were read with xprop on Fedora 44 (2026-10-07), not
	 * guessed; matching is strstr() and case-sensitive. A tool that opens a
	 * _NET_WM_WINDOW_TYPE_DIALOG window (blueman-manager, the lxpolkit
	 * prompt) floats without a rule — updatewindowtype() does it. The
	 * drop-down terminal (droptermclass) floats in applyrules() itself.
	 *
	 * There is deliberately no rule for Firefox itself. The stock one sent
	 * "Firefox" to tag 9, but the class is "firefox" on Void (it was
	 * "org.mozilla.firefox" on Fedora 44), so it never matched — and
	 * Firefox opening where you are is the wanted behaviour. */
	/* class                   instance  title  tags mask  isfloating  isfullscreen  monitor */
	{ "Gimp",                  NULL,     NULL,  0,         1,          0,            -1 },
	{ "pavucontrol",           NULL,     NULL,  0,         1,          0,            -1 },
	{ "Gpick",                 NULL,     NULL,  0,         1,          0,            -1 },
	{ "org.gnome.FileRoller",  NULL,     NULL,  0,         1,          0,            -1 },
	{ "Nm-connection-editor",  NULL,     NULL,  0,         1,          0,            -1 },
	/* Every terminal a status-bar click opens (nmtui, htop, the system upgrade):
	 * block_term in dwmblocks/scripts/dwm-blockutil gives each the class
	 * dots-float-<tool>, and strstr() makes this one rule match them all, so a
	 * new pop-up needs no rebuild. */
	{ "dots-float-",           NULL,     NULL,  0,         1,          0,            -1 },
	/* Firefox's Picture-in-Picture player (xprop on Void, 2026-11-12): class
	 * "firefox", instance "Toolkit", title "Picture-in-Picture". It is a
	 * _NET_WM_WINDOW_TYPE_NORMAL window, so without a rule it was tiled
	 * across the whole tag. The class is NULL because it differs per
	 * packaging (see above); the title alone would also float a browser
	 * window on a page with that name, hence the instance too. */
	{ NULL,                    "Toolkit", "Picture-in-Picture", 0, 1,     0,            -1 },
};

/* layout(s) */
static const float mfact     = 0.55; /* factor of master area size [0.05..0.95] */
static const int nmaster     = 1;    /* number of clients in master area */
static const int resizehints = 1;    /* 1 means respect size hints in tiled resizals */
static const int lockfullscreen = 1; /* 1 will force focus on the fullscreen window */
static const int refreshrate = 120;  /* refresh rate (per second) for client move/resize */

static const Layout layouts[] = {
	/* symbol     arrange function */
	{ "[]=",      tile },    /* first entry is default */
	{ "><>",      NULL },    /* no layout function means floating behavior */
	{ "[M]",      monocle },
};

/* key definitions */
#define MODKEY Mod4Mask
#define TAGKEYS(KEY,TAG) \
	{ MODKEY,                       KEY,      view,           {.ui = 1 << TAG} }, \
	{ MODKEY|ControlMask,           KEY,      toggleview,     {.ui = 1 << TAG} }, \
	{ MODKEY|ShiftMask,             KEY,      tag,            {.ui = 1 << TAG} }, \
	{ MODKEY|ControlMask|ShiftMask, KEY,      toggletag,      {.ui = 1 << TAG} },

/* helper for spawning shell commands in the pre dwm-5.0 fashion */
#define SHCMD(cmd) { .v = (const char*[]){ "/bin/sh", "-c", cmd, NULL } }

#define STATUSBAR "dwmblocks"

/* commands */
static char dmenumon[2] = "0"; /* component of dmenucmd, manipulated in spawn() */
/* No -nb/-nf/-sb/-sf here on purpose: dmenu's xresources patch reads
 * dmenu.background/foreground/selbackground/selforeground, but explicit
 * CLI colour flags override them. Passing them would pin the launcher to
 * these compiled-in colours and it would never follow the theme. With
 * them omitted dmenu uses the themed values when the theming engine has
 * run, and the config.def.h defaults otherwise.
 *
 * dwm-apps (config/dwm/bin) lists only applications with a .desktop entry
 * — rofi's drun, not dmenu_run's every-binary-on-PATH — and hands its
 * arguments to dmenu. The array keeps the name dmenucmd because spawn() in
 * dwm.c compares against it to fill in dmenumon. */
static const char *dmenucmd[] = { "dwm-apps", "-m", dmenumon, "-fn", dmenufont, NULL };
/* alacritty is the primary terminal (GPU-accelerated, themed via
 * config/alacritty/alacritty.toml). st stays vendored, patched and
 * xresources-themed as the fallback for a machine with no working GL —
 * launch it by name from dmenu when that happens. */
static const char *termcmd[]  = { "alacritty", NULL };
static const char *powermenucmd[] = { "dwm-powermenu", NULL };
static const char *clipmenucmd[]  = { "dwm-clipmenu", NULL };
/* dropterm: Super+grave toggles one drop-down terminal, spawning it the
 * first time. dwm finds it again by this class (dwm.c applyrules()), so the
 * name must be the one droptermcmd passes. Size is a fraction of the
 * monitor's window area; it hangs from the top edge, centred. */
static const char droptermclass[] = "dots-dropterm";
static const float droptermw = 0.6f;
static const float droptermh = 0.45f;
static const char *droptermcmd[] = { "alacritty", "--class", droptermclass, NULL };

/* --- keybinds that are NOT here ---------------------------------------
 * Media, volume, mic, brightness, the theming engine (wallpaper select /
 * random / theme menu) and the app launchers live in config/sxhkd/sxhkdrc,
 * not in keys[] below. sxhkd is started from the dwm autostart hook.
 *
 * Do not re-add any of them here. dwm and sxhkd both call XGrabKey() on the
 * root window, and a keysym+modifier claimed by both goes to whichever
 * grabbed it first — the loser silently gets nothing, with no error to
 * point at. The two key sets are deliberately disjoint: dwm owns window
 * management plus Super+space (dwm-apps), Super+Return (terminal),
 * Super+Shift+x and Super+v; sxhkd owns the XF86* keys and the rest of
 * the Super space.
 *
 * The theming binds used to sit here commented out, needing a recompile to
 * enable. As sxhkd bindings they are simply live, and editing them costs
 * Super+Ctrl+r instead of a rebuild — which is the whole point of the
 * split. They moved from Mod+w to Super+w in the process.
 *
 * See KEYBINDINGS.md for the full table across both owners, and
 * docs/THEMING.md for what the theming commands drive.
 * --------------------------------------------------------------------- */

static const Key keys[] = {
	/* modifier                     key        function        argument */
	{ MODKEY,                       XK_space,  spawn,          {.v = dmenucmd } },
	{ MODKEY,                       XK_Return, spawn,          {.v = termcmd } },
	{ MODKEY,                       XK_b,      togglebar,      {0} },
	{ MODKEY,                       XK_j,      focusstack,     {.i = +1 } },
	{ MODKEY,                       XK_k,      focusstack,     {.i = -1 } },
	{ MODKEY,                       XK_i,      incnmaster,     {.i = +1 } },
	{ MODKEY,                       XK_d,      incnmaster,     {.i = -1 } },
	{ MODKEY,                       XK_h,      setmfact,       {.f = -0.05} },
	{ MODKEY,                       XK_l,      setmfact,       {.f = +0.05} },
	/* cfacts: the focused tiled window's share of its column's height */
	{ MODKEY|ShiftMask,             XK_k,      setcfact,       {.f = +0.25} },
	{ MODKEY|ShiftMask,             XK_j,      setcfact,       {.f = -0.25} },
	{ MODKEY|ShiftMask,             XK_o,      setcfact,       {.f =  0.00} },
	{ MODKEY|ShiftMask,             XK_Return, zoom,           {0} },
	{ MODKEY,                       XK_Tab,    view,           {0} },
	{ MODKEY|ShiftMask,             XK_q,      killclient,     {0} },
	{ MODKEY,                       XK_t,      setlayout,      {.v = &layouts[0]} },
	{ MODKEY,                       XK_f,      setlayout,      {.v = &layouts[1]} },
	{ MODKEY,                       XK_m,      setlayout,      {.v = &layouts[2]} },
	{ MODKEY|ControlMask,           XK_space,  setlayout,      {0} },
	{ MODKEY|ShiftMask,             XK_space,  togglefloating, {0} },
	{ MODKEY|ShiftMask,             XK_f,      togglefullscr,  {0} },
	{ MODKEY,                       XK_0,      view,           {.ui = ~0 } },
	{ MODKEY|ShiftMask,             XK_0,      tag,            {.ui = ~0 } },
	{ MODKEY,                       XK_comma,  focusmon,       {.i = -1 } },
	{ MODKEY,                       XK_period, focusmon,       {.i = +1 } },
	{ MODKEY|ShiftMask,             XK_comma,  tagmon,         {.i = -1 } },
	{ MODKEY|ShiftMask,             XK_period, tagmon,         {.i = +1 } },
	/* Dynamic scratchpads: stash whichever window is focused, cycle the
	 * stashed ones back, or drop one out of the set. These stay in dwm
	 * rather than moving to sxhkd (sub-task 4's split) because they call
	 * dwm's own C functions — there is nothing for sxhkd to spawn. */
	{ MODKEY|ShiftMask,             XK_s,      scratchpad_hide,   {0} },
	{ MODKEY,                       XK_s,      scratchpad_show,   {0} },
	{ MODKEY,                       XK_equal,  scratchpad_remove, {0} },
	TAGKEYS(                        XK_1,                      0)
	TAGKEYS(                        XK_2,                      1)
	TAGKEYS(                        XK_3,                      2)
	TAGKEYS(                        XK_4,                      3)
	TAGKEYS(                        XK_5,                      4)
	TAGKEYS(                        XK_6,                      5)
	TAGKEYS(                        XK_7,                      6)
	TAGKEYS(                        XK_8,                      7)
	TAGKEYS(                        XK_9,                      8)
	/* Exit dwm sits on Escape because Shift+q closes the focused window. */
	{ MODKEY|ShiftMask,             XK_Escape, quit,           {0} },
	{ MODKEY|ControlMask|ShiftMask, XK_q,      quit,           {1} },
	{ Mod4Mask|ShiftMask,           XK_x,      spawn,          {.v = powermenucmd } },
	{ Mod4Mask,                     XK_v,      spawn,          {.v = clipmenucmd } },
	{ Mod4Mask,                     XK_grave,  dropterm,       {.v = droptermcmd } },
};

/* button definitions */
/* click can be ClkTagBar, ClkLtSymbol, ClkStatusText, ClkWinTitle, ClkClientWin, or ClkRootWin */
static const Button buttons[] = {
	/* click                event mask      button          function        argument */
	{ ClkWinTitle,          0,              Button2,        zoom,           {0} },
	{ ClkStatusText,        0,              Button1,        sigstatusbar,   {.i = 1} },
	{ ClkStatusText,        0,              Button2,        sigstatusbar,   {.i = 2} },
	{ ClkStatusText,        0,              Button3,        sigstatusbar,   {.i = 3} },
	/* Scroll over the status bar. .i is the button number the statuscmd patch
	 * exports as $BUTTON to the clicked block; the block's own signal is
	 * supplied by the patch, so nothing here is per-block. Without these two
	 * rows a scroll on the bar is discarded before any block sees it --
	 * dwm-vol's 5% steps are the first user (roster Epic sub-task 7). */
	{ ClkStatusText,        0,              Button4,        sigstatusbar,   {.i = 4} },
	{ ClkStatusText,        0,              Button5,        sigstatusbar,   {.i = 5} },
	/* placemouse: a tiled window is dragged into another window's slot and
	 * stays tiled; {.i = 1} places by the dragged window's centre. A floating
	 * window (or the floating layout) moves freely. Super+middle-click floats
	 * a tiled window first. */
	{ ClkClientWin,         MODKEY,         Button1,        moveorplace,    {.i = 1} },
	{ ClkClientWin,         MODKEY,         Button2,        togglefloating, {0} },
	/* resizepoint: a floating window resizes from the corner nearest the
	 * grab, with no pointer warp. dragtile: a tiled one moves the master
	 * split (left/right) and its own nearer edge (up/down). */
	{ ClkClientWin,         MODKEY,         Button3,        resizemouse,    {0} },
	{ ClkTagBar,            0,              Button1,        view,           {0} },
	{ ClkTagBar,            0,              Button3,        toggleview,     {0} },
	{ ClkTagBar,            MODKEY,         Button1,        tag,            {0} },
	{ ClkTagBar,            MODKEY,         Button3,        toggletag,      {0} },
};

