{ config, lib, ... }:

{
  # Fontconfig: fonte adicional do sistema (CaskaydiaCove Nerd Font) com
  # fallback ordenado. Nao altera aliases globais monospace/sans-serif/serif.
  # O Noctalia continua usando a fonte default do sistema.
  home.file.".config/fontconfig/fonts.conf".text = ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
    <fontconfig>
      <match target="font">
        <test name="family">
          <string>CaskaydiaCove Nerd Font</string>
        </test>
        <edit name="family" mode="append" binding="same">
          <string>JetBrainsMono Nerd Font</string>
          <string>Noto Color Emoji</string>
        </edit>
      </match>

      <alias>
        <family>sans-serif</family>
        <prefer>
          <family>CaskaydiaCove Nerd Font</family>
          <family>JetBrainsMono Nerd Font</family>
          <family>Noto Color Emoji</family>
        </prefer>
        <default>
          <family>CaskaydiaCove Nerd Font</family>
        </default>
      </alias>

      <alias>
        <family>monospace</family>
        <prefer>
          <family>JetBrainsMono Nerd Font</family>
        </prefer>
        <default>
          <family>JetBrainsMono Nerd Font</family>
        </default>
      </alias>
    </fontconfig>
  '';

  home.file.".config/qt6ct/qt6ct.conf".text = ''
    [Appearance]
    color_scheme_path=/home/stardust/.config/qt6ct/colors/noctalia.conf
    custom_palette=true
    icon_theme=Papirus-Dark
    standard_dialogs=gtk3
    style=Fusion

    [Fonts]
    fixed="JetBrainsMono Nerd Font,10,-1,2,50,0,0,0,0,0"
    general="CaskaydiaCove Nerd Font,10,-1,5,50,0,0,0,0,0"

    [Interface]
    activate_item_on_single_click=1
    buttonbox_layout=0
    cursor_flash_time=1000
    dialog_buttons_have_icons=1
    double_click_interval=400
    gui_effects=@Invalid()
    keyboard_scheme=2
    menus_have_icons=true
    show_shortcuts_in_context_menus=true
    stylesheets=@Invalid()
    toolbutton_style=4
    underline_shortcut=1
    wheel_scroll_lines=3

    [SettingsWindow]
    geometry=@ByteArray(\x1\xd9\xd0\xcb\0\x3\0\0\0\0\0\0\0\0\0\0\0\0\x2\xde\0\0\x2$\0\0\0\0\0\0\0\0\0\0\x2\xde\0\0\x2$\0\0\0\0\x2\0\0\0\x5\0\0\0\0\0\0\0\0\0\0\0\x2\xde\0\0\x2$)

    [Troubleshooting]
    force_raster_widgets=1
    ignored_applications=@Invalid()
  '';
}
