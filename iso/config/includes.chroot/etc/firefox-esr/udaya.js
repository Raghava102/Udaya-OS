// Udaya OS: Firefox uses Udaya's own title bar (close, maximise, minimise) instead of
// drawing a second set of buttons and a shadow margin of its own, so a maximised Firefox
// fills the screen like every other app.
pref("browser.tabs.inTitlebar", 0);
pref("widget.gtk.non-native-titlebar-buttons.enabled", false);
