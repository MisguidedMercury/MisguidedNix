# Mango pinned to 0.14.4, the release this desktop's config, bar and IPC
# parsing were written for. nixpkgs ships 0.19, which renamed most config
# keywords (exec-once, windowrule, tagrule, gappih, focuscolor...) and the
# options the bar sets over IPC. 0.14.4 builds against wlroots 0.19 and
# scenefx 0.4.1, so both are pinned here too. Patched from 9 tags to 12
# (keybinds.conf binds Super+0, - and = to tags 10-12).
{
  fetchgit,
  mango,
  scenefx,
  wlroots_0_19,
}:

let
  scenefx_0_4 = (scenefx.override { wlroots_0_20 = wlroots_0_19; }).overrideAttrs (old: {
    version = "0.4.1";
    src = fetchgit {
      url = "https://github.com/wlrfx/scenefx.git";
      rev = "refs/tags/0.4.1";
      hash = "sha256-XD5EcquaHBg5spsN06fPHAjVCb1vOMM7oxmjZZ/PxIE=";
    };
  });
in
(mango.override {
  wlroots_0_20 = wlroots_0_19;
  scenefx = scenefx_0_4;
}).overrideAttrs
  (old: {
    version = "0.14.4";
    src = fetchgit {
      url = "https://github.com/mangowm/mango.git";
      rev = "refs/tags/0.14.4";
      hash = "sha256-WfQNALT+8ZbjZG2co1tz2dZZZw1tcU5ynuFe+vVMbV0=";
    };
    postPatch = (old.postPatch or "") + ''
      substituteInPlace src/config/preset.h \
        --replace-fail '"7", "8", "9",' '"7", "8", "9", "10", "11", "12",'
      # ext-workspace keeps its own name list; without 10-12 mango asserts
      # on a NULL workspace name at startup.
      substituteInPlace src/ext-protocol/ext-workspace.h \
        --replace-fail '"6", "7", "8", "9"};' '"6", "7", "8", "9", "10", "11", "12"};'
    '';
    passthru = (old.passthru or { }) // {
      scenefx = scenefx_0_4;
    };
  })
