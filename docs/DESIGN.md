# LastBite visual direction

Subject: end-of-day food bags moving from shop counter to customer or charity pickup. Audience: customers checking short pickup windows, busy shop staff, and charity collectors. Main job: make availability and pickup instructions clear. Assumption: English-language Android demo.

Palette & styling updated to match the SocialBrief reference site (`https://socialbrief-site.vercel.app/`): crisp warm paper ground, deep slate ink, electric indigo primary action, soft lilac highlights, and warm coral accent dot/status badges.

| Role | Hex | Use |
| --- | --- | --- |
| Indigo | `#5146C8` | Primary action, active navigation, launcher icon ground |
| Indigo Dark | `#4036AD` | Pressed/container text |
| Ink | `#242833` | Body text |
| Paper | `#FAF9F6` | Light background |
| Lilac | `#EEECFA` | Quiet ticket bands, selected chips, info boxes |
| Coral | `#F07B52` | Accent dot, pending highlights |
| Muted | `#606573` | Secondary text |
| Line | `#E4E2E8` | Crisp 1 px card/input/dropdown borders |
| Error | `#C62828` | Errors and disabled warnings |

Checked pairs: ink/paper 14.3:1, white/indigo 6.5:1, ink/coral 5.9:1, ink/lilac 12.1:1, muted/paper 5.6:1, `#F6F5F2`/`#12141C` dark 16.7:1.

Use platform Roboto with tight negative tracking on display/headings to stay crisp offline. Type scale: display 30/36 bold (`-0.6` tracking); heading 22/28 bold (`-0.3`); title 18/24 semibold; body 16/24 regular; detail 14/20 medium. Cards, inputs, dropdowns, dialogs and buttons use rounded 12–16 dp geometry with flat 1 px borders (no repeated shadows). Dropdowns use custom elevated rounded menus with icons and clear chevrons. Custom launcher icon (`assets/icon/app_icon.png`, resized to all 5 Android `mipmap-*/ic_launcher.png` densities) replaces the default Flutter icon.
