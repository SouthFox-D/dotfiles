(hl.monitor {
 :output "eDP-1"
 :mode "{%(if den-machine? "preferred" "2736x1824")%}"
 :position "auto"
 :scale "{%(if den-machine? "auto" "1.5")%}"
 :transform {%(if den-machine? "3" "0")%}
 })

(local terminal "kitty")
(local nyxt "all_proxy=http://127.0.0.1:10809 ~/.guix-home/profile/opt/nyxt-bin/nyxt")
(local menu "emacsclient -n --eval '(my/fox-run-launcher \"app-launcher-picker\")'")

(hl.on "hyprland.start"
  (fn []
    (hl.exec_cmd "emacs --daemon && sleep 5 && emacsclient -nc"
                 {:workspace "1 silent"})
    (hl.exec_cmd "firefox"
                 {:workspace "2 silent"})
    (hl.exec_cmd terminal
                 {:workspace "3 silent"})
    (hl.exec_cmd "~/.guix-home/profile/bin/anki"
                 {:workspace "7 silent"})
    (hl.exec_cmd "~/.guix-home/profile/opt/v2rayn-bin/v2rayN"
                 {:workspace "9 silent"})

    (hl.exec_cmd "waybar")
    (hl.exec_cmd "hyprpaper")
    (hl.exec_cmd "fcitx5 -d")
    (hl.exec_cmd "dunst")
    (hl.exec_cmd "wl-paste --watch cliphist store")
    (hl.exec_cmd "sleep 10 && ~/.local/bin/update-wallpaper")
    (hl.exec_cmd "kmonad -c ~/.config/kmonad/config.kbd")))

(hl.env "XCURSOR_SIZE" "24")
(hl.env "HYPRCURSOR_SIZE" "24")

(hl.config
 {:general {:gaps_in {%(if den-machine? "0" "5")%}
           :gaps_out {%(if den-machine? "0" "20")%}
           :border_size {%(if den-machine? "0" "2")%}
           :col {:active_border {:colors ["rgba(33ccffee)" "rgba(00ff99ee)"]
                                 :angle 45}
                 :inactive_border "rgba(595959aa)"}
           :resize_on_border false
           :allow_tearing false
           :layout "dwindle"}

   :decoration {:rounding 10
                :rounding_power 2
                :active_opacity 1.0
                :inactive_opacity 1.0
                :shadow {:enabled true
                         :range 4
                         :render_power 3
                         :color 0xee1a1a1a}
                :blur {:enabled true
                       :size 3
                       :passes 1
                       :vibrancy 0.1696}}
   :animations {:enabled true}})

(hl.curve "easeOutQuint"   {:type :bezier :points [[0.23 1] [0.32 1]]})
(hl.curve "easeInOutCubic" {:type :bezier :points [[0.65 0.05] [0.36 1]]})
(hl.curve "linear"         {:type :bezier :points [[0 0] [1 1]]})
(hl.curve "almostLinear"   {:type :bezier :points [[0.5 0.5] [0.75 1.0]]})
(hl.curve "quick"          {:type :bezier :points [[0.15 0] [0.1 1]]})
(hl.curve "md3_standard"   {:type :bezier :points [[0.2 0] [0 1]]})
(hl.curve "md3_decel"      {:type :bezier :points [[0.05 0.7] [0.1 1]]})
(hl.curve "md3_accel"      {:type :bezier :points [[0.3 0] [0.8 0.15]]})
(hl.curve "overshot"       {:type :bezier :points [[0.05 0.9] [0.1 1.1]]})
(hl.curve "crazyshot"      {:type :bezier :points [[0.1 1.5] [0.76 0.92]]})
(hl.curve "hyprnostretch"  {:type :bezier :points [[0.05 0.9] [0.1 1.0]]})
(hl.curve "menu_decel"     {:type :bezier :points [[0.1 1] [0 1]]})
(hl.curve "menu_accel"     {:type :bezier :points [[0.38 0.04] [1 0.07]]})
(hl.curve "easeInOutCirc"  {:type :bezier :points [[0.85 0] [0.15 1]]})
(hl.curve "easeOutCirc"    {:type :bezier :points [[0 0.55] [0.45 1]]})
(hl.curve "easeOutExpo"    {:type :bezier :points [[0.16 1] [0.3 1]]})
(hl.curve "softAcDecel"    {:type :bezier :points [[0.26 0.26] [0.15 1]]})
(hl.curve "md2"            {:type :bezier :points [[0.4 0] [0.2 1]]})

(hl.animation {:leaf "windows"          :enabled true :speed 3   :bezier "md3_decel"  :style "popin 60%"})
(hl.animation {:leaf "windowsIn"        :enabled true :speed 3   :bezier "md3_decel"  :style "popin 60%"})
(hl.animation {:leaf "windowsOut"       :enabled true :speed 3   :bezier "md3_accel"  :style "popin 60%"})
(hl.animation {:leaf "border"           :enabled true :speed 10  :bezier "default"})
(hl.animation {:leaf "fade"             :enabled true :speed 3   :bezier "md3_decel"})
(hl.animation {:leaf "layersIn"         :enabled true :speed 3   :bezier "menu_decel"})
(hl.animation {:leaf "layersOut"        :enabled true :speed 1.6 :bezier "menu_accel"})
(hl.animation {:leaf "fadeLayersIn"     :enabled true :speed 2   :bezier "menu_decel"})
(hl.animation {:leaf "fadeLayersOut"    :enabled true :speed 4.5 :bezier "menu_accel"})
(hl.animation {:leaf "workspaces"       :enabled true :speed 7   :bezier "menu_decel" :style "slide"})
(hl.animation {:leaf "specialWorkspace" :enabled true :speed 3   :bezier "md3_decel"  :style "slidevert"})

(hl.config
  {:dwindle {:preserve_split true}
   :master {:new_status "master"}
   :scrolling {:fullscreen_on_one_column true}
   :misc {:force_default_wallpaper -1
          :disable_hyprland_logo true}}
   :cursor {:inactive_timeout 3.0
            :hide_on_key_press true}
   )

(hl.config
  {:input {:kb_layout "us"
           :kb_variant ""
           :kb_model ""
           :kb_options ""
           :kb_rules ""

           :follow_mouse 1

           :sensitivity 0

           :touchpad {
             :natural_scroll true}
           :touchdevice {
             :transform {%(if den-machine? "3" "-1")%}
             }}})
(hl.gesture {:fingers 3
             :direction "horizontal"
             :action "workspace"})
(hl.device {:name "epic-mouse-v1"
            :sensitivity -0.5})

(local mainMod "SUPER")

(fn bind-elisp [key elisp-expr launcher?]
  (let [final-expr (if launcher?
                       (string.format "(my/fox-run-launcher \"%s\")" elisp-expr)
                       elisp-expr)
        sh-cmd (string.format "emacsclient -n --eval '%s'" final-expr)
        binding (string.format "%s + %s" mainMod key)]
    (hl.bind binding (hl.dsp.exec_cmd sh-cmd))))
(bind-elisp "B" "brotab-picker" true)
(bind-elisp "C" "my/org-roam-capture" true)
(bind-elisp "V" "clipboard-picker" true)
(bind-elisp "P" "(my/fox-pick-picker)")

(hl.bind (.. mainMod " + N") (hl.dsp.exec_cmd nyxt))
(hl.bind (.. mainMod " + T") (hl.dsp.exec_cmd terminal))
(hl.bind (.. mainMod " + SHIFT + K") (hl.dsp.window.close))
(hl.bind (.. mainMod " + DELETE") (hl.dsp.exit))
(hl.bind (.. mainMod " + E") (hl.dsp.exec_cmd "emacsclient -nc"))
(hl.bind (.. mainMod " + F") (hl.dsp.window.float {:action "toggle"}))
(hl.bind (.. mainMod " + L") (hl.dsp.exec_cmd "hyprlock"))
(hl.bind (.. mainMod " + R") (hl.dsp.exec_cmd menu))
(hl.bind "Print" (hl.dsp.exec_cmd "grim -g \"$(slurp -d)\" - | wl-copy"))

(hl.bind (.. mainMod " + left")  (hl.dsp.focus {:direction "left"}))
(hl.bind (.. mainMod " + right") (hl.dsp.focus {:direction "right"}))
(hl.bind (.. mainMod " + up")    (hl.dsp.focus {:direction "up"}))
(hl.bind (.. mainMod " + down")  (hl.dsp.focus {:direction "down"}))

(for [i 1 10]
  (let [key (% i 10)]
    (hl.bind (.. mainMod " + " key) (hl.dsp.focus {:workspace (tostring i)}))
    (hl.bind (.. mainMod " + SHIFT + " key) (hl.dsp.window.move {:workspace (tostring i)}))))

(hl.bind (.. mainMod " + S")          (hl.dsp.workspace.toggle_special "magic"))
(hl.bind (.. mainMod " + SHIFT + S")  (hl.dsp.window.move {:workspace "special:magic"}))
(hl.bind (.. mainMod " + SHIFT + I")  (hl.dsp.window.move {:workspace "special:im"}))
(hl.bind (.. mainMod " + mouse_down") (hl.dsp.focus {:workspace "e+1"}))
(hl.bind (.. mainMod " + mouse_up")   (hl.dsp.focus {:workspace "e-1"}))
(hl.bind (.. mainMod " + mouse:272")  (hl.dsp.window.drag) {:mouse true})
(hl.bind (.. mainMod " + mouse:273")  (hl.dsp.window.resize) {:mouse true})

(hl.bind "XF86AudioRaiseVolume" (hl.dsp.exec_cmd "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+") {:repeating true})
(hl.bind "XF86AudioLowerVolume" (hl.dsp.exec_cmd "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-") {:repeating true})
(hl.bind "XF86AudioMute" (hl.dsp.exec_cmd "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle") {:repeating true})
(hl.bind "XF86AudioMicMute" (hl.dsp.exec_cmd "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle") {:repeating true})
(hl.bind "XF86MonBrightnessUp" (hl.dsp.exec_cmd "brightnessctl s 10%+") {:repeating true})
(hl.bind "XF86MonBrightnessDown" (hl.dsp.exec_cmd "brightnessctl s 10%-") {:repeating true})
(hl.bind "XF86AudioNext" (hl.dsp.exec_cmd "playerctl next") {:locked true})
(hl.bind "XF86AudioPause" (hl.dsp.exec_cmd "playerctl play-pause") {:locked true})
(hl.bind "XF86AudioPlay" (hl.dsp.exec_cmd "playerctl play-pause") {:locked true})
(hl.bind "XF86AudioPrev" (hl.dsp.exec_cmd "playerctl previous") {:locked true})

(hl.bind "switch:on:Lid Switch" (hl.dsp.exec_cmd "hyprctl dispatch exec hyprlock && systemctl suspend") {:locked true})

(hl.window_rule
  {:name "fox-consult"
   :match {:class "emacs"
           :title "fox-consult"}
   :float true
   :center true
   :size "1200 600"})
(hl.window_rule
  {:name "suppress-maximize-events"
   :match {:class ".*"}
   :suppress_event "maximize"})
(hl.window_rule
  {:name "fix-xwayland-drags"
   :match {:class "^$"
           :title "^$"
           :xwayland true
           :float true
           :fullscreen false
           :pin false}
   :no_initial_focus true})
(hl.window_rule
  {:name "move-hyprland-run"
   :match {:class "hyprland-run"}
   :move "20 monitor_h-120"
   :float true})
